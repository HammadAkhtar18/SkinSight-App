"""Local academic account service. Passwords and bearer tokens are never stored in plaintext."""
import hashlib, hmac, os, re, secrets, sqlite3, time, threading
from pathlib import Path
from collections import defaultdict, deque
from fastapi import APIRouter, HTTPException, Request, Depends
from pydantic import BaseModel, Field, ConfigDict
from contextlib import closing

router=APIRouter(prefix='/v1/auth',tags=['local research accounts'])
DB=Path(os.getenv('SKINSIGHT_ACCOUNT_DB','private_accounts.sqlite3'))
TOKEN_TTL=12*3600
_guard=threading.Lock();_requests=defaultdict(deque)

def db():
    connection=sqlite3.connect(DB,timeout=10)
    connection.row_factory=sqlite3.Row
    connection.execute('PRAGMA foreign_keys=ON')
    connection.executescript('''CREATE TABLE IF NOT EXISTS accounts(id TEXT PRIMARY KEY, name TEXT NOT NULL, email TEXT UNIQUE NOT NULL, salt BLOB NOT NULL, password_hash BLOB NOT NULL);CREATE TABLE IF NOT EXISTS sessions(token_hash TEXT PRIMARY KEY, account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, expires INTEGER NOT NULL);''')
    try: os.chmod(DB,0o600)
    except OSError: pass
    return connection

def digest_password(password,salt): return hashlib.scrypt(password.encode('utf-8'),salt=salt,n=2**14,r=8,p=1,dklen=32)
def token_hash(token):return hashlib.sha256(token.encode()).hexdigest()
def clean_email(email):
    email=email.strip().lower()
    if len(email)>254 or not re.fullmatch(r'[^\s@]+@[^\s@]+\.[^\s@]+',email):raise HTTPException(422,'Enter a valid email address.')
    return email

def rate(request,email):
    key=((request.client.host if request.client else 'unknown'),email)
    now=time.monotonic()
    with _guard:
        if len(_requests)>4096:_requests.clear()
        q=_requests[key]
        while q and q[0]<now-60:q.popleft()
        if len(q)>=8:raise HTTPException(429,'Too many attempts. Try again in a minute.')
        q.append(now)

class Login(BaseModel):
    model_config=ConfigDict(extra='forbid')
    email:str=Field(min_length=3,max_length=254)
    password:str=Field(min_length=1,max_length=256)
class Signup(Login):
    name:str=Field(min_length=2,max_length=80)


def session(conn,account):
    token=secrets.token_urlsafe(32);expires=int(time.time())+TOKEN_TTL
    conn.execute('DELETE FROM sessions WHERE expires<=?',(int(time.time()),))
    conn.execute('INSERT INTO sessions VALUES(?,?,?)',(token_hash(token),account['id'],expires));conn.commit()
    return {'access_token':token,'token_type':'bearer','expires_in':TOKEN_TTL,'account':{'id':account['id'],'name':account['name'],'email':account['email']}}

@router.post('/signup',status_code=201)
def signup(body:Signup,request:Request):
    email=clean_email(body.email);rate(request,email);name=body.name.strip()
    if len(name)<2 or any(ord(ch)<32 for ch in name):raise HTTPException(422,'Enter your name.')
    if len(body.password)<12:raise HTTPException(422,'Use at least 12 characters for your password.')
    salt=secrets.token_bytes(16);hashed=digest_password(body.password,salt);uid=secrets.token_hex(16)
    with closing(db()) as conn:
        try: conn.execute('INSERT INTO accounts VALUES(?,?,?,?,?)',(uid,name,email,salt,hashed));conn.commit()
        except sqlite3.IntegrityError: raise HTTPException(409,'An account cannot be created with these details. Try signing in.')
        return session(conn,{'id':uid,'name':name,'email':email})

@router.post('/login')
def login(body:Login,request:Request):
    email=clean_email(body.email);rate(request,email)
    with closing(db()) as conn:
        user=conn.execute('SELECT * FROM accounts WHERE email=?',(email,)).fetchone()
        candidate=digest_password(body.password,user['salt'] if user else b'\x00'*16)
        if not hmac.compare_digest(candidate,user['password_hash'] if user else b'\x00'*32) or user is None:
            raise HTTPException(401,'Email or password is incorrect.')
        return session(conn,user)

def bearer(request):
    h=request.headers.get('authorization','');parts=h.split(' ',1)
    if len(parts)!=2 or parts[0].lower()!='bearer' or not 20<=len(parts[1])<=128:raise HTTPException(401,'Sign in first.')
    return token_hash(parts[1])

def current_user(request:Request):
    t=bearer(request)
    with closing(db()) as conn:
        u=conn.execute('SELECT a.id,a.name,a.email FROM accounts a JOIN sessions s ON s.account_id=a.id WHERE s.token_hash=? AND s.expires>?',(t,int(time.time()))).fetchone()
        if not u:raise HTTPException(401,'Session expired. Sign in again.')
        return dict(u)

@router.get('/me')
def me(user=Depends(current_user)): return {'account':user}
@router.post('/logout')
def logout(request:Request):
    t=bearer(request)
    with closing(db()) as conn:conn.execute('DELETE FROM sessions WHERE token_hash=?',(t,));conn.commit()
    return {'status':'signed_out'}
