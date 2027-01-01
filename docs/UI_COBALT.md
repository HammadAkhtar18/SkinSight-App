# SkinSight Cobalt

A product-led visual update to the existing academic research app. The UI still uses the existing FastAPI endpoints, account/session behavior, photo validation rules and pretrained model pipeline. There is no change to classifier accuracy or clinical scope.

## Palette

| Role | Color |
| --- | --- |
| Brand / actions | `#3158DB` |
| Primary text / camera console | `#18233B` |
| Page background | `#F7F8FA` |
| Brand tint | `#EAF0FF` |
| Secondary text | `#657084` |
| Verified photographic check | `#18755B` |
| Attention / uncertain check | `#93551C` |

Use blue for actions and navigation. Green and amber are status colors, not a patient's health score.

## Design changes

- One expressive cobalt assessment card with a small original vector camera illustration and high-contrast CTA.
- Current-session reporting is still truthful: history is opt-in and no photo is stored by the app.
- A dedicated dark photo-input console unifies the camera and gallery controls, with a real selected-image preview and an explicit research-consent step before analysis.
- The outcome timeline distinguishes passed, stopped and skipped stages; green is used only for actual passed checks.
- Original scan-mark vector is shared by the app header, account screen and splash. Matching icon assets are provided for Android, iOS and web using `tools/render_brand_icons.py`.
- Existing accessible form controls and capture guidance remain. Motion follows the operating system's reduced-animation preference where supported.

The camera graphic is decorative interface linework, not a clinical picture or a simulated classifier result.

Screenshots are actual Flutter widget renders, not conceptual mockups.
