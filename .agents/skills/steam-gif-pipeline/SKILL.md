---
name: steam-gif-pipeline
description: Rules for implementing yt-dlp, ffmpeg, and Steam GIF logic in Dart/Flutter Desktop.
---

# Steam GIF Pipeline Rules

1. Always invoke external binaries via `ProcessRunner` with `runInShell: false` and explicit `List<String>` arguments. Never build shell command strings.
2. Construct paths exclusively with `package:path` (`p.join`, `p.basenameWithoutExtension`).
3. Use `sRGB` conversion (`format=rgb24`) and optimized palette generation (`palettegen=stats_mode=diff:max_colors=256`, `paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle`).
4. Never hardcode OS-only paths outside `ToolLocatorService` fallback lists.
5. Enforce Steam's `5 MB` (`5242880` bytes) threshold consistently via `SteamPreset.maxSteamBytes`.
6. Clean up temporary downloaded clips in `finally` blocks and kill running subprocesses on cancel/dispose.
