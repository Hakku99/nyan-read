import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/modules/reader/reader_engine/text_layout_anchor.dart';

import '../tool/reader_baseline/baseline_support.dart';

void main() {
  for (final format in ['txt', 'epub']) {
    testWidgets('$format stays painted when resized in the background',
        (tester) async {
      final engine = await mountFixture(tester, format, PageTurnMode.tap);
      await perform(tester, engine.nextPage);
      final before = engine.getCurrentPosition()!;
      final page = find.byType(RestoreVisibility);

      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      // Only the metrics change forces a frame here; the frames that would
      // finish the restore do not run until the app resumes.
      tester.view.physicalSize = const Size(360, 600);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<RestoreVisibility>(page).covered.value, isTrue,
          reason: 'The restore must still be pending for this to test it.');
      expect(page, isNot(paintsNothing));

      [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      tester.view.physicalSize = baselineViewport;
      await tester.pumpAndSettle();
      expect(tester.widget<RestoreVisibility>(page).covered.value, isFalse);
      expect(page, isNot(paintsNothing));
      expectSameViewport(before, engine.getCurrentPosition()!);
    });
  }
}
