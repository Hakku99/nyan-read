import 'dart:async';

import '../../core/services/reader_preferences_service.dart';
import '../../core/utils/system_channel.dart';

/// Keeps the screen on while someone is reading, and lets it sleep again once
/// nobody has touched the page for [idleTimeout]: falling asleep over a book
/// must not drain the battery all night.
class ReadingWakeLock {
  ReadingWakeLock(
    this._preferences, {
    Future<void> Function(bool on) apply = SystemChannel.setKeepScreenOn,
  }) : _apply = apply {
    _preferences.addListener(_onPreferencesChanged);
  }

  /// Longer than any page takes to read, far shorter than a night.
  static const Duration idleTimeout = Duration(minutes: 10);

  final ReaderPreferencesService _preferences;
  final Future<void> Function(bool on) _apply;
  Timer? _idle;
  bool _held = false;

  /// The reader was shown or touched.
  void poke() {
    if (!_preferences.keepScreenOn) return;
    _set(true);
    _idle?.cancel();
    _idle = Timer(idleTimeout, release);
  }

  void release() {
    _idle?.cancel();
    _idle = null;
    _set(false);
  }

  void _onPreferencesChanged() {
    if (_preferences.keepScreenOn == _held) return;
    // Turning it on while idle waits for the next touch.
    if (!_preferences.keepScreenOn) release();
  }

  void _set(bool on) {
    if (_held == on) return;
    _held = on;
    // Best-effort; the channel logs its own failures.
    unawaited(_apply(on));
  }

  void dispose() {
    _preferences.removeListener(_onPreferencesChanged);
    release();
  }
}
