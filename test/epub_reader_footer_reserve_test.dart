import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/modules/reader/reader_engine/epub/epub_reader.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../tool/reader_baseline/baseline_support.dart';

void main() {
  testWidgets('EPUB body list stops above the footer label area',
      (tester) async {
    await mountFixture(tester, 'epub', PageTurnMode.tap);
    final bottom = tester.getBottomLeft(find.byType(ScrollablePositionedList));
    expect(bottom.dy, lessThanOrEqualTo(
        baselineViewport.height - kEpubFooterReserve));
  });
}
