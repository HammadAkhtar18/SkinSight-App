# SkinSight AI — V2
Flutter Android / iOS / Web + FastAPI academic research prototype. Built against the 21-class SkinSight proposal; the longer four-class research document is treated as historical feasibility guidance. No patient data, model checkpoints or external-service secrets are included.

## Run
1. Install Python 3.10+ and Flutter (stable, tested version recorded in `docs/TEST_RESULTS.md`).
2. In `backend/`: `python -m venv .venv`, activate it, `pip install -r requirements.txt`, then `python -m uvicorn app:app --host 127.0.0.1 --port 8000`.
3. In `mobile/`: `flutter pub get`, then `flutter run -d chrome --web-port 8080 --dart-define=SKINSIGHT_API_URL=http://127.0.0.1:8000`. The API permits the stated local origin by default. Use a secure context (localhost or HTTPS) for live web camera.
4. Android emulator: use `--dart-define=SKINSIGHT_API_URL=http://10.0.2.2:8000` with the debug localhost HTTP config. iOS simulator: loopback. On physical phones run a separately secured HTTPS research API reachable from the device and pass its URL as the dart define; configure exact web origins using `SKINSIGHT_CORS_ORIGINS`.

## What works now
- Overview, responsive desktop/mobile navigation, gallery selection and live camera screen with permission/failure handling, previews, explicit submission, quality report, condition library with 21 labels, optional volatile history with deletion, API status.
- Backend validates image bytes, supported formats, pixel/byte limits, decoded dimensions, blur/brightness/contrast/noise proxy. It strips EXIF from decoded inputs and does not save images. These heuristic thresholds are preliminary, not clinically validated. Recoverable warnings request retake rather than applying unvalidated enhancement. Skin presence is explicitly unverified unless a validated research engine is connected.
- No forced prediction. With no model bundle, an acceptable image returns `unavailable`; poor-quality images return `rejected` or `retake`.

## Connect a trained research model
The supplied documents and training PDF contain results, not executable weights. The original 39.53% macro-F1 development model is uncalibrated and the locked test was not evaluated. A working medical classifier is deliberately not faked. Keep this as a demonstration, not clinical decision-making.

An optional ONNX adapter is included. Export a classifier with **raw logits** for the exact 21 classes in the manifest, an independently tested skin-vs-nonskin gate and a separate in-domain/unknown gate (both return one probability). All graphs consume float32 NCHW batch 1 RGB inputs, using the preprocessing declared in the manifest. Adjust sizes, normalization and crop implementation to match validated training exactly. Convert the current research bundle separately only after validation; the current seven-model joblib/PyTorch artifacts are not interchangeable with this ONNX contract. Never rename a 22-class output as 21 classes or map Unknown/Normal to healthy.

Fit temperature and thresholds on held-out validation/calibration data; use independently sourced normal, unknown, non-skin and varied skin-tone/device examples. Keep the locked test untouched during model selection. Record validation evidence and SHA-256 hashes. The default manifest template has intentionally invalid blank thresholds/evidence. `pip install -r requirements-model.txt`; set `SKINSIGHT_RESEARCH_MANIFEST` to the completed manifest path and launch `python -m uvicorn serve_research:app --host 127.0.0.1 --port 8000`. This path is optional and requires real artifacts. It rejects uncalibrated/domain-failed/unsupported predictions; it is not clinically certified. Merely filling the manifest is not an independent validation.

## API
- `GET /v1/health` readiness, research mode, no image retention
- `GET /v1/classes` taxonomy and disclaimer
- `POST /v1/assess` raw image bytes, max 8 MB, JPEG/PNG/WebP. Typed status: `rejected`, `retake`, `unavailable`, `unknown`, or `research_result`. Only a verified research result carries a label and calibrated research score. Never expose this development API publicly without authentication, rate limits, TLS, security/consent review, and independent clinical assessment.

## Tests
Backend: `cd backend && python -m unittest discover -s tests -v`
Flutter: `cd mobile && flutter analyze && flutter test && flutter build web --dart-define=SKINSIGHT_API_URL=http://127.0.0.1:8000`

See `docs/REFERENCE_AUDIT.md` and `docs/TEST_RESULTS.md`. The app does not prescribe treatments or offer a diagnostic chatbot. The interface is accessible and supports actual research-only workflow; it does not claim disease detection accuracy.

### V2 UI update
Premium responsive visual system, bundled fonts and custom animated artwork; scan stepper, guided live camera, searchable and bookmarkable category library, educational detail sheets, synthetic sample report preview, expandable quality metrics and floating mobile navigation. See `docs/DESIGN_SYSTEM_V2.md` and actual Flutter render previews (`docs/v2-*.png`). Existing backend contract and model safety restrictions are preserved.

## V3 update (start here)
Use [README_V3_QUICK_START.md](README_V3_QUICK_START.md) for the new model-enabled backend and branded account flow. The earlier V2 quality-only route remains available. V3 adds a pinned public-model downloader; experimental skin relevance gate and two separately loaded PacificRM classifiers, with account-gated academic-only comparison and no forced diagnosis, plus account signup/login/logout (now powered by Firebase Authentication). The licensed CLIP and ViT model archives are stored in the [pretrained-v3 GitHub release](https://github.com/HammadAkhtar18/SkinSight-App/releases/tag/pretrained-v3). Extract them into `backend/` to provision the weights locally, or use the pinned downloader. EfficientNet remains an optional original-source download because its redistribution license is not declared. Do not use this as medical assessment.

## Interface refinement (previous design)

The current UI focuses on practical photo checks, session activity and readable research reports rather than decorative artwork. See [design decisions and product references](docs/UI_REFINEMENT.md).

[Overview](docs/ui-refined-overview.png) · [Scan](docs/ui-refined-scan.png) · [Capture guide](docs/ui-refined-capture-guide.png) · [Report](docs/ui-refined-report.png) · [Login](docs/ui-refined-login.png)

The inference and account APIs are unchanged.


## Cobalt interface (current)

[Design system and decisions](docs/UI_COBALT.md) · [Home](docs/ui-cobalt-overview.png) · [Scan](docs/ui-cobalt-scan.png) · [Report](docs/ui-cobalt-report.png) · [Login](docs/ui-cobalt-login.png) · [Desktop](docs/ui-cobalt-desktop.png)

The Cobalt refresh uses the same research-only backend and model setup; no new model claims or data-retention behavior.


## Firebase Authentication (current)

Firebase replaces the earlier local-account service. [Read the Firebase setup guide](docs/FIREBASE_AUTH_SETUP.md) to link an actual Firebase project or demonstrate with the local Auth emulator. No private Firebase Admin credentials or live-project config are committed. Guest mode remains available for image quality; authenticated users must explicitly opt in to research comparison.
