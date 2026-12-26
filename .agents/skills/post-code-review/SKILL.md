---
name: post-code-review
description: Post-implementation diff and architecture review checklist for gifikindyr.
---

# Post-Code Review Checklist

1. Check `lib/ui/` for forbidden imports/calls: no `Process`, no `File` writes, no `runInShell: true`.
2. Verify all state/event hierarchies use Dart 3 `sealed class` with exhaustive `switch`.
3. Verify granular reactivity (`ValueNotifier` / `ValueListenableBuilder`) and proper `dispose()` calls.
4. Ensure no deprecated `withOpacity` calls (use `Color.withValues(alpha: ...)`).
5. Ensure no stale `8 MB` limit or Windows-only hardcoding leaked into code or UI text.
6. Keep UI widgets atomic and readable (prefer <= 150 lines per file).
