# Firebase Authentication setup

SkinSight now uses the official Firebase/FlutterFire SDK instead of the SQLite account service. Firebase manages email/password creation, sign-in, password reset, persisted sessions and automatic ID-token refresh. The FastAPI service verifies Firebase ID tokens, including project, validity, revocation and disabled accounts. Guests can perform image-quality checks only. Research comparison requires an authenticated email/password account plus explicit academic-only consent.

**No live Firebase project is configured in this checkout.** The included placeholder is intentionally fail-closed. Never send or commit a Firebase Admin service-account private key.

## A. Link your own live Firebase project

1. Sign into the [Firebase console](https://console.firebase.google.com/) and open or create the SkinSight project.
2. In **Authentication → Sign-in method**, enable **Email/Password**. Consider enforcing a 12-character password policy in the Firebase console; the UI already requires 12 characters for new passwords.
3. Install the official Firebase and FlutterFire CLIs and authenticate using your own Google account:
   ```powershell
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   cd mobile
   flutterfire configure --project=YOUR_PROJECT_ID --platforms=android,ios,web
   flutter pub get
   ```
   The configure command replaces `mobile/lib/firebase_options.dart` with the registered app's public client configuration. Use the existing Android package / iOS bundle identifiers. Follow the CLI's platform setup prompts. Add your web deployment's exact authorized domain under Firebase Auth settings where applicable.

4. Backend: set the exact same project ID and supply Application Default Credentials (ADC) with the Firebase Auth permissions required to read user records for revocation checks. A service account can be configured on your server, or use Google Cloud's attached identity. For local development, keep a service-account JSON **outside this repository** and restrict file access. Do not upload it to GitHub or the Flutter app.

   In Windows PowerShell, from `backend` (after activating the Python venv):
   ```powershell
   $env:SKINSIGHT_FIREBASE_PROJECT_ID = "YOUR_PROJECT_ID"
   $env:GOOGLE_APPLICATION_CREDENTIALS = "C:\secure\skinsight-admin.json"
   python -m pip install -r requirements-pretrained.txt
   python run_pretrained.py --with-efficientnet
   ```
   On macOS/Linux use `export SKINSIGHT_FIREBASE_PROJECT_ID=...` and `export GOOGLE_APPLICATION_CREDENTIALS=/secure/path`. Use HTTPS and restricted CORS origins for real-device deployments. Do not set emulator environment variables for a live deployment.

5. Launch Flutter as in [the quick start](../README_V3_QUICK_START.md). Test signup, logout, login, forgot password, persisted login after restart, and research comparison. Check the user appears in **Firebase Authentication → Users**. The backend's `GET /v1/auth/me` with an actual Firebase ID token confirms the identity. Old SQLite accounts are not migrated; users must register again. Do not import old hashes into Firebase or expose passwords.

Email/password and recovery are implemented. Email verification enforcement and other providers (Google/Apple/phone) are not enabled by this change.

## B. Demonstrate locally without any Google sign-in or live project

Run the official Firebase Authentication emulator on your own machine. Synthetic example accounts and reset emails stay in the emulator. The demo is deliberately isolated:

Terminal 1 (repo root):
```
firebase emulators:start --only auth --project demo-skinsight
```

Terminal 2 (backend, PowerShell):
```powershell
$env:SKINSIGHT_FIREBASE_PROJECT_ID = "demo-skinsight"
$env:FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099"
$env:SKINSIGHT_ALLOW_AUTH_EMULATOR = "1"
python -m pip install -r requirements.txt
python -m uvicorn app:app --host 127.0.0.1 --port 8000
```
Use the equivalent `export` commands for macOS/Linux. To run pretrained models instead, install `requirements-pretrained.txt` and run `python run_pretrained.py --with-efficientnet`. This keeps inference local.

Terminal 3 (mobile):
```
flutter run -d chrome --web-port 8080 --dart-define=SKINSIGHT_FIREBASE_EMULATOR=true --dart-define=SKINSIGHT_API_URL=http://127.0.0.1:8000
```
Android debug emulator: use the backend host `10.0.2.2`; FlutterFire maps the local Auth emulator host automatically. iOS simulator uses localhost. Native builds require device-specific toolchains. Never expose the Auth emulator or demo token mode to a public interface. The backend rejects emulator mode unless explicitly enabled, for a demo project and loopback emulator.

## Automated checks

- Backend: `python -m unittest discover -s tests -v` (from backend).
- Real local Firebase emulator REST and Admin SDK smoke test: from repo root run `firebase emulators:exec --only auth --project demo-skinsight "cd backend && python tests/firebase_emulator_smoke.py"`.
- Flutter normal checks: `flutter analyze`, `flutter test`, `flutter build web` (from mobile).
- Optional live Flutter SDK emulator test: from repo root run `firebase emulators:exec --only auth --project demo-skinsight "cd mobile && flutter test --platform chrome --dart-define=SKINSIGHT_FIREBASE_EMULATOR=true test/firebase_emulator_sdk_test.dart"`.

Official references: [FlutterFire setup](https://firebase.google.com/docs/flutter/setup), [password authentication](https://firebase.google.com/docs/auth/flutter/password-auth), [ID-token verification](https://firebase.google.com/docs/auth/admin/verify-id-tokens), [Admin setup](https://firebase.google.com/docs/admin/setup), [local Auth emulator](https://firebase.google.com/docs/emulator-suite/connect_auth).

### Verified implementation

The backend test suite passed 19 tests. The official Auth emulator passed real email/password creation, login, incorrect-password rejection, Firebase Admin ID-token verification, consent-gated model invocation and guest rejection. The Flutter SDK also passed its Chrome emulator test (signup, logout, login, wrong password, ID token, consent header and reset-email request). This environment could not fetch the Firebase JS CDN from the test browser; the browser test loaded the exact supported official Firebase JS 13.4.0 package from a local, temporary bundle instead. No emulator test credentials, tokens or SDK bundles are committed. Native APK/iOS device authentication and a live Firebase project still need to be tested after project configuration.

If your browser likewise cannot reach the CDN, you can reproduce the optional test-only setup: install `firebase@13.4.0` and `esbuild` in a temporary npm folder; bundle an entry file containing `import * as core from 'firebase/app'; import * as auth from 'firebase/auth'; window.firebase_core = core; window.firebase_auth = auth;` with `npx esbuild fixture.js --bundle --format=iife --platform=browser --outfile=firebase.bundle.js`. Serve that file on a loopback-only static server at port 8765 and add `--dart-define=SKINSIGHT_TEST_FIREBASE_SDK_URL=http://127.0.0.1:8765/firebase.bundle.js` to the optional Flutter SDK test. This loader only exists in the test directory. Normal app builds use FlutterFire's standard pinned-version Firebase JS CDN initialization.
