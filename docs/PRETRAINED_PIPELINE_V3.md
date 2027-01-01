# V3: Layered academic model inference

The app preserves the prior V2 visual language and the original seven-model from-scratch FYP benchmark. The new **pretrained** path is a separate academic experiment, not a claim that the FYP's locked test has been passed.

## Actual loaded weights

| Stage | Model and exact revision | Artifact | Role |
|---|---|---|---|
| 1 | Image quality (existing heuristics) | Python/Pillow/NumPy | Reject corrupt, blurry, clipped, low-resolution and poor contrast inputs |
| 2 | [Xenova/clip-vit-base-patch32](https://huggingface.co/Xenova/clip-vit-base-patch32), `6b7c523703ae26e39be4b03774966f8571c7f523` (quantized OpenAI CLIP conversion, MIT metadata) | `onnx/model_quantized.onnx` 153,695,702 bytes | Zero-shot experimental skin-photo relevance vs non-skin prompts |
| 3 | [LaurianeMD/vit-skin-disease](https://huggingface.co/LaurianeMD/vit-skin-disease), `1b4fccab2c8b83bf6964e394c40f0dcdd21b1d1c` (Apache-2.0 metadata) | `model.safetensors` 343,285,496 bytes | PacificRM 22-category ViT classifier |
| 3 optional | [smon2006/skin-disease-detection](https://huggingface.co/smon2006/skin-disease-detection), `f5a85ae34b1d537537d24352ffce17d1dc01a826` | `efficientnet_b0_skin_disease_74_9_acc.pth` 16,452,691 bytes | Second PacificRM 22-category classifier (the public checkpoint is available, but reuse license is not declared; confirm publisher permission before redistribution/commercial use) |

The second classifier's architecture, resize and class order are documented by its [author's inference source](https://github.com/smon2006/Skin-Disease-Detection/blob/main/frontend.py). ViT class order and preprocessing are loaded from its own published configuration. No remote executable model code or unsafe full-pickle loading is enabled. All three large weight files were downloaded and checksum-verified. For distribution, the source includes a pinned downloader; the [pretrained-v3 GitHub release](https://github.com/HammadAkhtar18/SkinSight-App/releases/tag/pretrained-v3) contains the unmodified licensed CLIP and ViT weight archives, companion configs, licenses and archive checksums. The optional EfficientNet checkpoint is not mirrored because its publisher has not declared a redistribution license. Extract the licensed archives into `backend/` or use the downloader once. The download script never sends images to model providers. Model inference runs locally on the backend.

The optional MedConvNeXt candidate was not integrated because its current checkpoint's precise PacificRM version and label/preprocessing provenance were not verified. The original publisher's quantized ViT API did not have verified downloadable weights. We used the two concrete 22-output PacificRM checkpoints instead.

## Flow and limitations

1. Quality gate prevents inference on unsuitable photographic input.
2. CLIP experimental gate distinguishes *skin-image-like* from objects, plants, animals, screenshots and other prompts; it is a generic zero-shot model, not a clinically validated skin detector. The skin-prompt score and max positive–negative margin thresholds (0.66, 0.18) are provisional heuristics, not calibrated probabilities. This can reject real skin or admit non-skin. Rejected inputs **never** call the disease classifiers.
3. ViT and optional EfficientNet run after the gate. Use the first one's own preprocessing and the second one's 300×300 normalized input. Require provisional top score >= 0.60, no Unknown/Normal winner and agreement between enabled classifiers. Any failure abstains. Unknown/Normal never means proven healthy.
4. A signed-in researcher must explicitly opt in to academic-only experimental model comparisons. The response keeps `prediction` and `confidence` null for this path. Unvalidated raw-score observations are separate, visibly labelled, not medical diagnoses. Guest mode runs photographic quality checks only. A separately validated ONNX research bundle remains supported through `serve_research.py`.

Neither the public publisher's reported accuracy nor these tests establish real-world reliability. Both disease models were trained on PacificRM, so they may overlap with the FYP's locked data. Validate the skin relevance gate using genuinely unseen diverse skin images, screenshots, leaves, objects and unrelated skin conditions. Fit calibration and thresholds on independent calibration data, assess coverage and failure rates, sex/age/skin-tone/device subgroups, and compare on independent test data. Keep patient health information out of this academic prototype. Do not use it to diagnose, prescribe or delay clinician assessment.

## Verified software smoke test
All three checkpoints instantiated in the CPU environment. On a synthetic 320×320 checkerboard that passed photographic quality, the CLIP gate produced a skin prompt aggregate ~0.086 and a positive–negative margin ~−0.638; the pipeline marked disease inference **skipped**. Separately, each disease classifier returned a 22-value finite softmax tensor summing to 1 on a synthetic input. No disease labels were disclosed from that shape test. The actual FastAPI endpoint was called with a temporary test account and the synthetic image; confirmed gate-rejected status, null diagnosis and confidence, skipped classifier stage, and logout/token revocation. These are software checks, not accuracy evaluation.
