/// Flutter's scroll positions animate even when the system asks for no
/// animations, so the engines have to jump (§4.4). The PDF engine is covered in
/// pdf_page_presentation_test.dart.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';

import '../tool/reader_baseline/baseline_support.dart';

void main() {
  for (final format in ['txt', 'epub']) {
    testWidgets('$format: a turn jumps to where it would have slid',
        (tester) async {
      final engine = await mountFixture(tester, format, PageTurnMode.swipe);
      final scroll = tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .first
          .position;
      final start = scroll.pixels;

      final slide = engine.nextPage();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final partWay = scroll.pixels;
      await tester.pumpAndSettle();
      await slide;
      final target = scroll.pixels;
      expect(partWay, inExclusiveRange(start, target));
      final landed = engine.getCurrentPosition()!;
      await perform(tester, engine.previousPage);
      expect(scroll.pixels, closeTo(start, .01));

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      unawaited(engine.nextPage());
      expect(scroll.pixels, closeTo(target, .01));
      await tester.pumpAndSettle();
      expectSameViewport(landed, engine.getCurrentPosition()!);

      unawaited(engine.previousPage());
      expect(scroll.pixels, closeTo(start, .01));
      await tester.pumpAndSettle();
    });
  }
}
