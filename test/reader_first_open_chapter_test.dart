import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/services/database_service.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/modules/reader/reader_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/reader_baseline/baseline_support.dart';

/// A book nobody has opened yet.
class _NewBookDb extends DatabaseService {
  @override
  Future<void> updateBookPosition(
      String bookId, String positionType, String positionPayload,
      {double? progress}) async {}
  @override
  Future<Map<String, dynamic>?> getBookPosition(String bookId) async => null;
  @override
  Future<List<Map<String, dynamic>>> getHighlights(String bookId) async =>
      const [];
  @override
  Future<List<Map<String, dynamic>>> getBookmarks(String bookId) async =>
      const [];
}

void main() {
  testWidgets('a book opened for the first time names its first chapter',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = ReaderPreferencesService();
    await prefs.initialize();
    final file = await tester.runAsync(() => writeFixture('txt', [
          for (var c = 1; c <= 3; c++) ...[
            '第$c章 测试',
            for (var i = 0; i < 20; i++) '正文第$i段，用来占满一页。' * 4,
          ],
        ]));
    final saved = <String?>[];
    final controller = ReaderController(
      Book(id: 'b', title: 't', author: '', filePath: file!.path, format: 'txt'),
      readerPreferencesService: prefs,
      databaseService: _NewBookDb(),
      onChapterSaved: saved.add,
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => controller.engine.buildReader(context),
        ),
      ),
    ));
    controller.init();
    for (var i = 0; i < 100 && controller.currentChapterIndex == null; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(controller.errorState, isNull);
    expect(controller.chapters, hasLength(3));
    expect(controller.currentChapterIndex, 0);

    // The shelf gets the name with the position, not at some other time.
    expect(saved, isEmpty);
    await tester.runAsync(controller.progressManager.saveCurrentPosition);
    expect(saved, ['第1章 测试']);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
    await tester.pump(const Duration(seconds: 1));
  });
}
