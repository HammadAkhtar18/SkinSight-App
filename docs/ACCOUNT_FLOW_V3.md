> Historical V3 notes: local SQLite login was superseded by [Firebase Authentication](FIREBASE_AUTH_SETUP.md). The old account service is no longer exposed.

# Account onboarding
- Branded animated splash, SkinSight vector logo and matching Android/iOS/web app icon assets.
- Login/signup routes with validated form fields, password visibility, confirmation, loading/error states, local account API, and guest fallback. A password requires at least 12 characters at signup.
- Local FastAPI signup/login/me/logout with SQLite, random salted scrypt password hashes, hashed opaque bearer tokens, expiry, server revocation, parameterized SQL and basic per-IP/email throttling. Client keeps only the live token in memory; logout clears the client and revokes the server token where reachable. Guest has no account. Session image/report history is voluntary and in memory only.
- This is a local academic authentication service, not a public production account platform. No email verification, password recovery, OAuth, or public identity service is claimed. Add secure HTTPS, full abuse controls, secret management, privacy review, and independent security testing before any public deployment. The local account database is ignored and not distributed.
