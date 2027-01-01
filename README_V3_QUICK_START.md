# SkinSight V3: Quick start (Windows / macOS / Linux)
The model integration was tested with real pretrained checkpoints, but the app remains an academic research prototype. It must not be used to diagnose or assess a person's health.

**Authentication update:** Before live sign-in, configure Firebase using [Firebase Authentication setup](docs/FIREBASE_AUTH_SETUP.md). For local demonstrations without an account, use its isolated Auth emulator. Without either configuration, guest quality checks still work.

## 1. Start backend with the pretrained models
Open a terminal in `backend`. Use Python 3.11 or 3.12, Flutter stable compatible with Dart 3.14.4.

```
python -m venv .venv
```
Activate on Windows PowerShell: `.venv\Scripts\Activate.ps1`; macOS/Linux: `source .venv/bin/activate`.

For a CPU-only installation on supported Windows/Linux systems:
```
python -m pip install torch torchvision --index-url https://download.pytorch.org/whl/cpu
python -m pip install -r requirements-pretrained.txt
python run_pretrained.py --with-efficientnet
```
On macOS install torch/torchvision from normal PyPI using `python -m pip install -r requirements-pretrained.txt`; run the same last command. First run downloads ~514 MB of pinned model files; each large checkpoint's SHA-256 is checked. No patient image is sent to a remote model. The optional EfficientNet checkpoint has no declared reuse license; before redistribution or non-academic use, contact the publisher yourself. For ViT plus skin gate without EfficientNet, run `python run_pretrained.py`.

**Already downloaded or want an offline model setup?** Download the two ZIPs and `SHA256SUMS.txt` from the [pretrained-v3 release](https://github.com/HammadAkhtar18/SkinSight-App/releases/tag/pretrained-v3), verify the archive checksums, and extract both ZIPs into `backend/` (they already contain `pretrained_models/`). `python run_pretrained.py` verifies and reuses the local files; use `--with-efficientnet` only if you want the optional second classifier to download from its original source. Python/Flutter dependencies must already be installed for offline use.

The backend starts on `127.0.0.1:8000`. To check loaded models open `/v1/health` in a browser or the app's System dialog. You should see `pretrained_ready: true`. For only quality checks and configured Firebase authentication (no model download), install `requirements.txt` and use `python -m uvicorn app:app --host 127.0.0.1 --port 8000`.

## 2. Run Flutter
In `mobile` run `flutter pub get`, then `flutter run -d chrome --web-port 8080 --dart-define=SKINSIGHT_API_URL=http://127.0.0.1:8000`.
For the Android emulator use `--dart-define=SKINSIGHT_API_URL=http://10.0.2.2:8000`; for physical devices use a private HTTPS backend reachable by the device. Configure exact CORS origins for web clients. Native Android/iOS toolchains are required to build native packages.

## 3. Test the flow
Launch app → branded splash → sign up or log in with Firebase → Scan → choose an **academic research image** → opt into Experimental model comparison → Analyze image. Quality runs first, then skin relevance, and then disease classifiers only if accepted. If the relevance gate fails, disease classification is skipped. If models disagree, select Unknown/Normal or have weak scores, the system abstains. Raw experimental comparison outputs are separate from clinical prediction/confidence fields; no diagnosis is provided. Guest mode is quality-only. You can open the synthetic example report from the overview without an image.

Do not upload patient images or rely on these models for medical decisions. Actual clinical suitability has not been established. See `docs/PRETRAINED_PIPELINE_V3.md` and `docs/ACCOUNT_FLOW_V3.md`.
