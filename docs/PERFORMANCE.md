# Nyan Read Performance Playbook

How to check a change against the performance rules in [`AGENTS.md`](../AGENTS.md).
The rules themselves live there (§2.3 state, §2.4 persistence, §3.4 performance) and are
not repeated here. Past measurements are in [READER_HISTORY.md](READER_HISTORY.md); they
describe the builds they were taken on and certify nothing newer.

## 1) What to look for in review

Beyond the rules in `AGENTS.md`:

- The 1 s reading heartbeat must not rebuild the reader page.
- A collapsed overlay stays cheap: it does not rebuild with every progress tick.
- Page turns and taps show no burst of dropped frames.
- Opening a book never stalls the UI thread.
- Pending debounced settings are written on pause, detach and exit.
- Add `RepaintBoundary` only where repaint churn has been observed.

## 2) Verification

CI (`.github/workflows/reader-ci.yml`) runs `flutter analyze` and the full test suite on
every pull request. There is no automated performance gate.

When touching `lib/modules/reader/**`, `database_service.dart` or preference persistence,
run these locally first:

```bash
flutter analyze
flutter test test/reader_controller_brightness_test.dart test/reader_menu_test.dart test/reading_progress_manager_test.dart test/txt_reader_chapter_detection_test.dart test/txt_reader_pagination_invalidation_test.dart
```

Three cases in `txt_reader_pagination_invalidation_test.dart` are skipped on Windows because
isolate pagination can deadlock there inside `testWidgets`. CI runs the full suite on Windows
only, so **CI never runs those three**. Run that file on macOS or Linux after changing TXT
pagination or up/down page turning.

Manual smoke test:

- Open a TXT, an EPUB and a PDF: no loading hang.
- Show and hide the reader controls repeatedly.
- Drag the brightness, warmth and font sliders, send the app to the background, resume,
  reopen the book: the values are kept.

For frame timing, use a profile build on a real device. Debug builds and emulators do not
give representative numbers.

## 3) Pull request checklist

For performance-sensitive changes:

- [ ] Each value still has one owner (`AGENTS.md` §3.3)
- [ ] No new broad `watch`, and no high-frequency `notifyListeners()`
- [ ] No heavy work or I/O in `build()` or on the main isolate
- [ ] Debounced writes still debounced, and flushed on exit
- [ ] Related tests updated and passing

## 4) Design token check

```bash
dart run tool/check_design_tokens.dart
```

It finds `Color(0x...)` literals in `lib/` outside `nyan_colors.dart` and
`theme_presets.dart`. It is **not part of CI and currently fails** with 21 existing
literals (2026-12-31). Do not add new ones; the existing ones go when their page moves to
the rules in `AGENTS.md` §4. It does not scan `test/` and does not catch `Colors.*`.
