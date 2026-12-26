---
name: verify-and-test
description: Deterministic verification gates before marking a phase or change complete.
---

# Verify and Test Gates

Run from `gifikindyr/`:

```powershell
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

Optional local smoke test (requires `ffmpeg` installed, no internet needed):

```powershell
flutter test --tags=integration
```

Required result:
- Format: 0 files changed.
- Analyze: 0 errors, 0 warnings, 0 lints.
- Tests: 100% passing.
