# Requirement traceability
Primary scope: `SkinSight_AI___Project_Proposal.pdf` (5-page 21-class FYDP proposal). The 61-page four-class feasibility document describes earlier dataset concerns; its narrower taxonomy is not mixed into the later proposal. Keeping source-aware grouping, quality checks and uncertainty rejection is still relevant.

| Proposal requirement | Implemented status / evidence |
|---|---|
| Web/mobile upload | Flutter byte-based gallery input; web build and widget tests; device-specific verification still required. |
| Live runtime camera | `camera` live preview, explicit permission handled by plugin, no audio, lifecycle/disposal safeguards, gallery fallback. Native hardware tests remain necessary. |
| Image quality gate | Real server-side checks for decoded dimensions, pixel limit, clipping, brightness, contrast, Laplacian-based sharpness and texture/noise proxy. Thresholds are preliminary and not dermatologically validated. |
| Recoverable enhancement | Deferred until experimentally validated against a model. Current app gives retake advice rather than modifying lesions or risking train/inference mismatch. |
| 21-class taxonomy | Server and UI list exact 21 PacificRM disease categories; no Unknown/Normal-as-healthy conflation. |
| CNN / SVM / RF / KNN / fusion benchmarking | Existing seven-model research output reviewed previously; no new weights or training run included here. Preserve the benchmark separately. |
| Classifier, skin presence, calibrated confidence, OOD | Optional local ONNX adapter checks artifact hashes, exact output shape/taxonomy, declared preprocessing, explicit fitted temperature and skin/domain/confidence thresholds. Actual gate/model weights and independent validation are required; default server reports model unavailable. |
| Responsible result | Separate typed rejected / retake / unavailable / unknown / research-result states. Clinical disclaimers, dermatologist recommendation, no treatment chatbot, no diagnostic claim. |
| Privacy and safety | No accounts required, no image storage, no secrets, explicit image submission, scoped local CORS, HTTPS for remote API, opt-in volatile summary history. Public deployment needs additional security and privacy review. |
| Fair evaluation | No invented model accuracy or clinical results. Perform patient-aware independent tests and validation on skin tones, devices and unknown/normal conditions. |
