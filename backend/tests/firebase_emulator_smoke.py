"""Live local-only Auth emulator check, not collected in ordinary unit tests.

Start the Firebase Auth emulator for demo-skinsight before running.
Never contacts a real Firebase project; creates and deletes an isolated test account.
"""
import os, secrets, io, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import httpx
from fastapi.testclient import TestClient
from PIL import Image
import numpy as np

os.environ["SKINSIGHT_FIREBASE_PROJECT_ID"]="demo-skinsight"
os.environ["SKINSIGHT_ALLOW_AUTH_EMULATOR"]="1"
os.environ["FIREBASE_AUTH_EMULATOR_HOST"]="127.0.0.1:9099"
os.environ["NO_PROXY"] = "127.0.0.1,localhost"
os.environ["no_proxy"] = "127.0.0.1,localhost"
import app as mod

base="http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:"
email=f"skinsight-{secrets.token_hex(5)}@example.invalid"
password=secrets.token_urlsafe(24)
c=TestClient(mod.app)
def firebase(action, data): return httpx.post(base+action+"?key=demo-key",json=data,timeout=10,trust_env=False)
created=firebase("signUp",{"email":email,"password":password,"returnSecureToken":True})
created.raise_for_status()
token=created.json()["idToken"]
try:
    logged=firebase("signInWithPassword",{"email":email,"password":password,"returnSecureToken":True})
    logged.raise_for_status()
    token=logged.json()["idToken"]
    headers={"Authorization":"Bearer "+token}
    response=c.get("/v1/auth/me",headers=headers)
    assert response.status_code==200, (response.status_code,response.json())
    assert response.json()["account"]["email"]==email
    assert firebase("signInWithPassword",{"email":email,"password":"not-the-password","returnSecureToken":True}).status_code==400
    # Malformed tokens must be rejected even in emulator mode.
    assert c.get("/v1/auth/me",headers={"Authorization":"Bearer bad.token.value.not-valid-123456"}).status_code==401
    class Pipeline:
        model_names=["test gate"]
        calls=0
        def analyze(self, _):
            self.calls+=1
            return {"status":"research_gate_rejected","message":"Synthetic gate rejection","pipeline_stages":[]}
    mod.public_pipeline=Pipeline()
    y,x=np.indices((320,320));buf=io.BytesIO()
    Image.fromarray(np.uint8(100+60*((x//8+y//8)%2))).save(buf,format="PNG")
    h={"Content-Type":"image/png","X-Research-Consent":"academic-only"}
    assert c.post("/v1/assess",content=buf.getvalue(),headers=h).status_code==401
    assert c.post("/v1/assess",content=buf.getvalue(),headers={"Content-Type":"image/png"}).status_code==200
    assert mod.public_pipeline.calls==0
    r=c.post("/v1/assess",content=buf.getvalue(),headers={**h,**headers})
    assert r.status_code==200,r.json()
    assert r.json()["status"]=="research_gate_rejected" and r.json()["prediction"] is None
    assert mod.public_pipeline.calls==1
    print("PASS: real Firebase emulator signup, login, bad password, ID token verification, research consent and guest restriction")
finally:
    firebase("delete",{"idToken":token}).raise_for_status()
    mod.public_pipeline=None
