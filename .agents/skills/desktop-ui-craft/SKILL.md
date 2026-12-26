---
name: desktop-ui-craft
description: Anti-AI-slop design rules for Flutter Desktop media tools, distilled from Google Gemini (gemini-frontend-design) and Anthropic (frontend-design).
---

# Desktop UI Craft Rules

1. **No SaaS card-soup:** Prefer flat hairline-separated panes (`1px` subtle borders) over identical stacked rounded cards.
2. **Workbench layout first:** Utility/media apps open directly into a 2-pane workspace (fixed compact inspector + dominant live preview stage), never a scrolling vertical form.
3. **Explicit color tokens:** Define named dark/light tokens (`bgBase`, `bgPanel`, `bgSurface`, `border`, `textPrimary`, `textMuted`, single `accent`). Avoid default `ColorScheme.fromSeed` mush or neon glows.
4. **Typography discipline:** At most 3 body sizes (e.g. `12`, `13`, `15`). Use sentence case (no tracked-out ALL-CAPS eyebrows). Always enable `FontFeature.tabularFigures()` on timers, dimensions, FPS, and file sizes.
5. **Restrained controls:** No orphan wrapping `ChoiceChip` rows; use aligned vertical lists or compact segmented toggles. No oversized floating pill buttons.
6. **Earned motion & quiet empty states:** Only animate direct user actions (tab switch, drawer expand). Empty preview states show real framing guidance, not decorative fluff.
7. **Always verify visually and deterministically:** Run `dart format`, `flutter analyze`, `flutter test`, and inspect a live build screenshot when changing layout.
