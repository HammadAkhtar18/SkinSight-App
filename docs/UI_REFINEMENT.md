# Product-focused interface refinement

This update keeps the V3 research backend, account/session behavior, safety rules, model pipeline and model files intact. It is an interface refinement, not evidence of improved classifier accuracy.

## Design references and decisions

- [Ada](https://ada.com/help/how-do-i-start-a-symptom-assessment/): foreground one primary assessment action and make the report a clear destination.
- [Miiskin](https://apps.apple.com/pk/app/miiskin/id1214795331): keep photographic workflows and private records separate; in SkinSight, history is still opt-in, in-memory report summaries, not photo storage.
- [Apple Health](https://support.apple.com/en-us/104997): build an overview out of meaningful recent activity and navigable categories instead of promotional illustrations.
- [SkinVision](https://www.skinvision.com/getting-started): make capture instructions and image review part of the flow. SkinSight is an academic prototype and does not inherit these products' medical status, claims or functionality.

No other application's logo, screenshot, iconography or exact layout was copied.

## Updated interactions

- Mobile and desktop overview: single prominent photo-check action, real session activity (including a truthful empty state), three practical navigation rows, and compact study-mode notice.
- Scan: distinct camera and gallery choices, tappable photo guide, clear empty state, research consent before analysis, busy-state scrim, and automatic scrolling to the new result when the request completes.
- Report: explicit passed, stopped and skipped stage labels, without fabricated confidence or health outcomes.
- Account: compact branded header, one segmented mode selector, keyboard actions, autofill hints, and a live password-length requirement.
- Neutral surfaces, a single teal accent, sans-serif body and titles, white navigation, responsive typography, accessible tap targets and reduced-motion-aware step transitions.

The original V3 source and model download instructions remain valid.
