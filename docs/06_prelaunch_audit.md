# Gifikindyr — Pre-Launch Comprehensive Audit

Consolidated read-only audit conducted by 5 parallel specialized subagents before the initial public commit under **PolyForm Noncommercial 1.0.0**.

## Summary of Priority Findings

### P0 — Blockers (Fixed in Phase 2)
1. **CLI Argument Injection (`--` missing + URL scheme validation)** — `media_probe_service.dart`, `ytdlp_service.dart` (missing `--` before URLs and `-i` before `ffprobe` path).
2. **Branding & Package ID leftovers (`steam_gif_maker` / `ClipGif`)** — `pubspec.yaml`, `lib/main.dart`, `lib/ui/settings/settings_view.dart`, `macos/Runner/Configs/AppInfo.xcconfig`, `macos/Runner.xcodeproj/project.pbxproj`, `Runner.xcscheme`, `linux/CMakeLists.txt`, `linux/runner/my_application.cc`, `gif_job_repository.dart` (`clipgif_output` vs `gifikindyr_output` mismatch).
3. **`Slider` `AssertionError` on `customWidth > 1280`** — `preset_selector.dart` clamped to `1280` while ViewModel/storage allow `1920`.
4. **`AppDependencies.dispose()` never called** — `lib/app/app.dart` leaked ViewModels & active subprocesses on shutdown.
5. **Uncaught `ProcessException` / `tempDir` failures** — `media_probe_service.dart` and `home_viewmodel.dart:start()`.
6. **`Ctrl+Enter` shortcut bypasses safety dialogs & tab scope** — `lib/app/app.dart` called `homeVm.start()` directly even on `Dependencies` tab.
7. **`PipelineFailed` vertical overflow at `920×620`** — `gif_preview_card.dart` lacked `SingleChildScrollView`.
8. **CI Actions unpinned** — `.github/workflows/ci.yml` used floating `@v4`/`@v2` tags.

### P1 — High Impact (Fixed in Phase 2)
1. **`cancel()` race conditions & concurrency guard** — `gif_job_repository.dart` and `process_runner_service.dart` (strict UTF-8 decoder -> `allowMalformed: true`).
2. **Atomic writes & write serialization** — `managed_binary_installer_service.dart` (delete-after-rename, HTTPS enforcement, `chmod --`), `settings_storage_service.dart` (temp file + atomic rename, allowlist `browserCookies`), `gif_patcher_service.dart`.
3. **macOS `Release.entitlements` App Sandbox** — disable sandbox so non-App-Store builds can invoke `yt-dlp`/`ffmpeg` and download verified `yt-dlp`.
4. **ViewModel `_disposed` guards & stale `pipelineState` / `imageCache` eviction** — `home_viewmodel.dart`, `settings_viewmodel.dart`, `gif_preview_stage.dart`.
5. **UI/UX M3E polish & modularization (<= 150 lines/file)** — split `home_view.dart`, `gif_preview_card.dart`, `preset_selector.dart`, `source_form_card.dart`, `settings_view.dart`, `progress_log_panel.dart`; separate `warn` from `accent`; `MediaQuery.disableAnimationsOf` + `Semantics` on `M3EWavyProgressBar`; `>= 32 dp` hit targets.
6. **Docs cleanup & `release.yml`** — exclude internal Spanish drafts and mirrored third-party `docs/references/`; add tag-driven `.github/workflows/release.yml` (explicitly noting only Windows is currently tested).
7. **Core unit/widget test coverage** — add direct tests for `GifJobRepository`, `ToolRepository`, `SettingsViewModel`, and `MediaProbeService.probe()` / `HomeView` status summary.

### P2 — Post-v0.1.0 Roadmap
- Optional `gifski` high-quality encoder integration (inspired by `ScreenToGif` / `GifDrop`).
- Drag-and-drop local video onto the stage.
- Optional crop / aspect-ratio controls and burned-in YouTube subtitles.
- Custom macOS `.icns` and Linux desktop icon assets (currently Windows `.ico` is custom).
- Sub-second trim precision and log-line path redaction.
- Signed/notarized macOS & Windows installers.
