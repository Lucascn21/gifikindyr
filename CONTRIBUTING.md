# Contributing to Gifikindyr

Thanks for helping improve **Gifikindyr**!

## Development Setup

- Install Flutter (stable) and platform desktop build tools.
- Install `ffmpeg` (and `yt-dlp` if testing YouTube mode).
- Run `flutter pub get`.

## Quality Gates

Before opening a pull request, please make sure all local checks pass:

```bash
dart format lib test
flutter analyze
flutter test --exclude-tags=integration
```

If you change external process invocation or GIF encoding arguments, add or update the corresponding unit test under `test/services/`.

## Code Guidelines

- Follow the layered architecture (`lib/domain/`, `lib/data/`, `lib/ui/`).
- Keep all external process calls shell-free (`runInShell: false`).
- Keep UI text in English and consistent with the existing Material 3 Expressive darkroom aesthetic.
- Note that contributions are submitted under the same terms as the repository license ([PolyForm Noncommercial 1.0.0](LICENSE)).
