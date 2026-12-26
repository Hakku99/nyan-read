import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/modules/reader/reading_wake_lock.dart';

void main() {
  testWidgets('holds the screen while touched, lets go when idle or off',
      (tester) async {
    final calls = <bool>[];
    final prefs = ReaderPreferencesService();
    final lock = ReadingWakeLock(prefs, apply: (on) async => calls.add(on));

    lock.poke();
    await tester.pump(const Duration(minutes: 9));
    lock.poke(); // A page turn restarts the idle clock.
    await tester.pump(const Duration(minutes: 9));
    expect(calls, [true]);
    await tester.pump(const Duration(minutes: 1));
    expect(calls, [true, false]);

    lock.poke();
    await prefs.setKeepScreenOn(false);
    expect(calls, [true, false, true, false]);
    lock.poke();
    expect(calls, hasLength(4));

    lock.dispose();
    prefs.dispose();
  });
}
