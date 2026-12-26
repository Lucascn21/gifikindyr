---
name: pre-eval-spec
description: Checklist before implementing features or fixes in gifikindyr.
---

# Pre-Evaluation Checklist

1. Read only the relevant file(s) in `docs/references/` (see `docs/references/INDEX.md`).
2. Verify any new pub.dev dependency version, maintenance status, and desktop support (Windows/macOS/Linux).
3. Confirm Steam constraints still apply:
   - Max artwork upload size: `5 MB` (`5242880` bytes), NOT `8 MB`.
   - Preset widths: Artwork main `506`, Artwork side `100`, Featured `630`, Avatar `184`.
   - Trailing-byte patch: `0x3B -> 0x21` (optional, GIF only).
4. List the exact layers to modify (`domain`, `data/services`, `data/repositories`, `ui`) and the unit/widget tests required.
