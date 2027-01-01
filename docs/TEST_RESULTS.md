# Verification results

Environment: Linux cloud development machine, Flutter 3.50.4 stable, Dart 3.14.4. Python 3.12. This is source-code verification, not medical validation.

- `flutter analyze`: no issues found.
- `flutter test`: 3 tests passed (phone-width navigation and status UI, unavailable-state data suppression, unverified result rejection). Actual Flutter widgets rendered in a separate visual smoke test at 390×844 and 1280×900; preview PNGs included. No device camera was used by widget tests.
- `flutter build web`: succeeded (compiled JavaScript web build; Wasm compatibility dry run succeeded).
- `python -m unittest discover -s tests -v`: 10 backend tests passed, including bounded upload, malformed input, poor quality, missing/unknown/unverified model and model exception.
- Backend HTTP smoke test: launched Uvicorn, GET health, uploaded synthetic 320×320 PNG via POST; got real quality measurements, status `unavailable`, null prediction and confidence, as expected with no model bundle.
- Python compilation of app and optional ONNX adapter succeeded. Real ONNX inference was not exercised because research classifier, skin/domain gate weights and calibration evidence were not provided.
- Browser end-to-end testing was attempted but the installed Chromium launcher has no browser binary; Playwright's browser download returned HTTP 403. Web is compiled and widget-tested, but not manually browser-tested. Verify gallery/camera and backend connection on a device before the presentation.
- Android/iOS project scaffolds, icon assets and permissions included. Native APK/IPA builds and real hardware camera tests were not run: Android SDK and iOS/Xcode toolchain are unavailable here. Build on a suitably configured machine.

Academic prototype only: do not use training output as proof of clinical reliability. The acceptance criteria for a real model and independent evaluation are unresolved.

## V2 aesthetic and interactive redesign
- Actual visual widget rendering at 390×844 and 1280×900 with the bundled DM Sans and Fraunces fonts. Preview screenshots (`v2-*.png`) are from Flutter render tests, not design mockups.
- `flutter analyze`: no issues.
- Four tests passed including a separate visual render/interaction smoke test; the portable source contains three tests, now covering navigation, search, bookmark filters, condition detail sheet, backend status, and fail-closed results. The temporary machine-specific rendering helper is kept outside the distribution.
- Ten backend tests still passed; API and inference constraints unchanged.
- The sample report is labelled synthetic and contains only quality measurements from a prior test image (no disease prediction).
- Native camera and device build limitations still apply.
- V2 `flutter build web`: succeeded; Wasm dry run also succeeded. No native hardware or real browser runtime test was performed in V2.

## V3 account and real pretrained integration
- Exact published SHA-256 checks verified for quantized CLIP gate, ViT safetensors and optional EfficientNet-B0 weights. All three instantiated in CPU research environment (PyTorch 2.16.0+cpu, Transformers 4.57.6, ONNX Runtime 1.32.0). A synthetic checkerboard passed the photographic quality check but failed the actual CLIP gate, so disease inference was skipped. Both classifiers separately produced finite 22-way probability tensors on a synthetic input. No real patient image was processed. These are integration tests, not clinical validation.
- Real model FastAPI endpoint integration tested using a temporary local account: signup, header consent, actual non-skin gate rejection, classifier skipped, null prediction/confidence, logout and revoked token. No personal or model account database is packaged.
- Backend suite: 16 tests passed, including account creation, password/token hashing, auth failure, session revocation, consent gating and stopping the cascade when the relevance gate fails. Conditional raw model outputs are separate from clinical prediction/confidence.
- Flutter analysis: no issues. Six tests passed including five portable widget/unit tests and one temporary render/interaction test. The latter rendered real splash, login, signup, guest scan and layered synthetic report previews at 390×844. It was kept outside the distribution because of SDK-specific font paths.
- All models, account flows and server checks remain academic research-only, not validated for clinical use. Native Android/iOS builds, hardware camera and browser runtime have not been tested on actual devices.
- Final V3 `flutter build web`: succeeded; Wasm compatibility dry run succeeded. The static compiled web client requires the local backend for accounts and inference; no public deployment performed.
