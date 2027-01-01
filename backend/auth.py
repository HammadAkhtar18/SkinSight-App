"""Firebase authentication boundary. No local passwords, account DB, or fallback tokens."""
import os
from functools import lru_cache
from fastapi import APIRouter, Depends, HTTPException, Request
import firebase_admin
from firebase_admin import auth as firebase_auth
from firebase_admin import exceptions as firebase_errors
from google.auth.exceptions import GoogleAuthError

router = APIRouter(prefix="/v1/auth", tags=["Firebase research accounts"])

def config():
    project = os.getenv("SKINSIGHT_FIREBASE_PROJECT_ID", "").strip()
    emulator = os.getenv("FIREBASE_AUTH_EMULATOR_HOST", "").strip()
    allow_emulator = os.getenv("SKINSIGHT_ALLOW_AUTH_EMULATOR") == "1"
    if emulator or allow_emulator:
        # The Auth emulator issues unsigned test tokens. Never accept them in
        # production, against real projects or through a remote emulator.
        host, sep, port = emulator.rpartition(":")
        if not (allow_emulator and project.startswith("demo-") and sep
                and host in ("127.0.0.1", "localhost") and port.isdigit()
                and 0 < int(port) < 65536):
            raise HTTPException(503, "Unsafe Firebase emulator configuration.")
    if not project:
        raise HTTPException(503, "Firebase Authentication is not configured on the backend.")
    if project.startswith("demo-") and not allow_emulator:
        raise HTTPException(503, "Demo Firebase projects require the local Auth emulator.")
    return project, emulator

@lru_cache(maxsize=1)
def admin_app(project: str):
    # Explicit project identity; production credentials come only from ADC,
    # never a bundled service account key or a mobile client configuration.
    return firebase_admin.initialize_app(options={"projectId": project}, name="skinsight-auth")

def bearer(request: Request):
    parts = request.headers.get("authorization", "").split(" ", 1)
    if (len(parts) != 2 or parts[0].lower() != "bearer"
            or not 30 <= len(parts[1]) <= 8192 or parts[1].count(".") != 2):
        raise HTTPException(401, "Sign in with Firebase first.")
    return parts[1]

def current_user(request: Request):
    token = bearer(request)
    project, _ = config()
    try:
        # Verify project, signature, expiry and account/token revocation.
        claims = firebase_auth.verify_id_token(token, app=admin_app(project), check_revoked=True)
    except (firebase_auth.InvalidIdTokenError, firebase_auth.ExpiredIdTokenError,
            firebase_auth.RevokedIdTokenError, firebase_auth.UserDisabledError,
            firebase_auth.UserNotFoundError, ValueError):
        raise HTTPException(401, "Invalid or expired Firebase session. Sign in again.")
    except (firebase_errors.FirebaseError, GoogleAuthError):
        # Don't leak credentials, tokens, upstream error messages or internals.
        raise HTTPException(503, "Firebase verification is temporarily unavailable.")
    uid = claims.get("uid")
    email = claims.get("email")
    provider = claims.get("firebase", {}).get("sign_in_provider")
    if not isinstance(uid, str) or not uid or not isinstance(email, str) or not email or provider != "password":
        raise HTTPException(401, "An authenticated email/password account is required.")
    name = claims.get("name")
    return {"id": uid, "name": name if isinstance(name, str) and name.strip() else email.split("@")[0],
            "email": email, "email_verified": claims.get("email_verified") is True}

@router.get("/me")
def me(user=Depends(current_user)):
    return {"account": user}
