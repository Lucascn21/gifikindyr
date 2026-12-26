# Gifikindyr

![Gifikindyr icon](docs/gifikindyr_icon.png)

**Gifikindyr** is a lightweight, cross-platform **Flutter Desktop** app for turning YouTube clips and local videos into crisp, size-targeted animated GIFs — with built-in presets for general sharing and Steam profile showcases.

> **Status:** Active desktop build (**Windows tested**; macOS and Linux CI builds are currently **untested / experimental** and unsigned).
> **License:** Source-available under [PolyForm Noncommercial 1.0.0](LICENSE) — free for personal and noncommercial use and redistribution; commercial use requires separate permission.

---

## Screenshots

### Studio (Loaded with trim controls)
![Gifikindyr Studio loaded](docs/screenshots/studio_loaded.png)

### Studio (Idle state)
![Gifikindyr Studio idle](docs/screenshots/studio_idle.png)

### Dependencies
![Gifikindyr Dependencies](docs/screenshots/dependencies.png)

---

## Features

- **YouTube & local video sources** with independent per-tab state (switching tabs preserves your loaded video and trim range).
- **Load → Trim → Preview → Export** workflow with progressive disclosure and dirty-state gating.
- **Fast animated previews** (`Preview`) using a separate `480p` clip cache, while final exports use `1080p` with keyframe-accurate cuts.
- **Presets & size targets:** General (`480 px`, `720 px`, `Custom`) and Steam (`506 px` main, `100 px` side, `630 px` featured, `184 px` avatar), with `5 MB`, `10 MB`, or unlimited targets and one-click `Auto-fit`.
- **Optional Steam trailer patch (`0x3B → 0x21`)** and showcase upload helpers.
- **Granular dependency checks:** Local mode only requires `ffmpeg`; YouTube mode requires `yt-dlp` + `ffmpeg`. Includes copyable OS install commands and an opt-in SHA-256-verified managed `yt-dlp` downloader.
- **Zero-shell execution:** External processes run with `runInShell: false` and explicit argument lists.
- **Keyboard shortcuts:** `Ctrl+1` (Studio), `Ctrl+2` (Dependencies), `Ctrl+Enter` (Export GIF), `Esc` (Cancel).

---

## Requirements

- **[FFmpeg](https://ffmpeg.org/)** (`ffmpeg` + `ffprobe`) — required for all modes.
- **[yt-dlp](https://github.com/yt-dlp/yt-dlp)** — required for YouTube URLs only (can also be downloaded directly from the **Dependencies** tab with SHA-256 verification).

### Quick Install

- **Windows (WinGet):** `winget install Gyan.FFmpeg yt-dlp.yt-dlp`
- **macOS (Homebrew):** `brew install ffmpeg yt-dlp`
- **Linux (apt):** `sudo apt install ffmpeg yt-dlp` *(or install latest `yt-dlp` from its official release)*

---

## Build from Source

Requires **Flutter** (stable, Dart 3.12+) and the desktop toolchain for your OS.

```bash
git clone https://github.com/lucascn21/gifikindyr.git
cd gifikindyr
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test --exclude-tags=integration
flutter build windows --release   # or macos / linux
```

The Windows release executable is output to:

```text
build/windows/x64/runner/Release/Gifikindyr.exe
```

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for local checks and pull request guidelines.

## Security

To report a vulnerability, please follow [SECURITY.md](SECURITY.md).

## License

**Gifikindyr** is licensed under the **[PolyForm Noncommercial License 1.0.0](LICENSE)** (`SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0`).
You may use, modify, and redistribute it for **noncommercial purposes** as long as you keep the license terms and required notice intact. Commercial use requires a separate license from the author (`lucascn21`).
