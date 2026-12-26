import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/services/feature_manager.dart';
import 'package:nyan_read/core/services/privacy_screen_service.dart';
import 'package:nyan_read/core/services/riverpod_providers.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/modules/reader/controllers/content_meta_manager.dart';
import 'package:nyan_read/modules/reader/controllers/reader_controller.dart';
import 'package:nyan_read/modules/reader/reader_engine/reader_engine.dart';
import 'package:nyan_read/modules/reader/reader_engine/text_search.dart';
import 'package:nyan_read/modules/reader/widgets/reader_search_page.dart';

(Uint8List, List<int>) _encode(List<String> paragraphs) {
  final bytes = BytesBuilder();
  final ranges = <int>[];
  for (final text in paragraphs) {
    ranges.add(bytes.length);
    bytes.add(utf8.encode(text));
    ranges.add(bytes.length);
  }
  return (bytes.toBytes(), ranges);
}

class _Meta extends Fake implements ContentMetaManager {
  @override
  int? chapterIndexFor(ReadingPosition position) =>
      position.paragraphIndex! >= 5 ? 1 : 0;
}

class _Controller extends Fake implements ReaderController {
  @override
  final book =
      Book(id: 'b', title: 'T', author: '', filePath: 'b.txt', format: 'txt');
  @override
  final ContentMetaManager metaManager = _Meta();
  @override
  final chapters = const [
    ReaderChapter(title: '第一章', locator: ChapterLocator(chapterIndex: 0)),
    ReaderChapter(title: '第二章', locator: ChapterLocator(chapterIndex: 5)),
  ];
  final queries = <String>[];

  @override
  Stream<List<ReaderSearchHit>> search(String query) {
    queries.add(query);
    return Stream.fromIterable([
      for (final i in [2, 7])
        findInText('前面的字找到$query后面的字', searchPattern(query)!, i).toList(),
    ]);
  }
}

void main() {
  test('finds every occurrence, ignoring case, at offsets of the drawn text',
      () async {
    final (bytes, ranges) =
        _encode(['  The Cat and the cat', '', '图片路径cat', '一只猫😀cat坐着，说 a.c']);
    final hits = await searchParagraphs(bytes, ranges, 'CAT',
        skip: (i) => i == 2, trim: true);

    expect(hits.map((h) => (h.index, h.start, h.end)),
        [(0, 4, 7), (0, 16, 19), (3, 5, 8)]);
    expect(hits.last.position.textOffset, 5);
    expect(hits.last.before, '一只猫😀');
    expect(hits.last.after, '坐着，说 a.c');
    // The query is text, not a pattern.
    expect(await searchParagraphs(bytes, ranges, 'a.c'), hasLength(1));
    expect(await searchParagraphs(bytes, ranges, '   '), isEmpty);
  });

  test('stops at the limit', () async {
    final (bytes, ranges) = _encode(['啊' * 400, '啊' * 400]);
    expect(
        await searchParagraphs(bytes, ranges, '啊'), hasLength(kMaxSearchHits));
  });

  test('PDF line ends do not hide a word', () {
    const page = '他说今天天\r\n气很好 a hyphen\u0002\r\nated  word';
    final weather = findInText(page, searchPattern('天气', acrossLines: true)!, 4,
            isPage: true)
        .single;
    expect(page.substring(weather.start, weather.end), '天\r\n气');
    expect(weather.position.pageNumber, 5);
    final word = findInText(
        page, searchPattern('hyphenated word', acrossLines: true)!, 4);
    expect(word, hasLength(1));
  });

  testWidgets(
      'the page lists hits with their chapter and returns the tapped one',
      (tester) async {
    final controller = _Controller();
    ReaderSearchHit? chosen;
    await tester.pumpWidget(ProviderScope(
        overrides: [
          featureManagerRpProvider.overrideWithValue(FeatureManager()),
          privacyScreenRpProvider
              .overrideWithValue(PrivacyScreenService(nativeEnabled: false)),
        ],
        child: MaterialApp(
          theme: themePresets[ThemePreset.creamLight]!.themeData,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => chosen = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ReaderSearchPage(
                      controller: controller, isPrivate: false),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '关');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), '关键');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(controller.queries, ['关键'], reason: 'typing is debounced');
    expect(find.text('2 处结果'), findsOneWidget);
    expect(find.text('第一章'), findsOneWidget);
    await tester.tap(find.text('第二章'));
    await tester.pumpAndSettle();
    expect(chosen?.index, 7);
  });
}
