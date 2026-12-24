import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/models/highlight.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/modules/reader/reader_engine/pdf/pdf_page_overlay.dart';
import 'package:nyan_read/modules/reader/reader_engine/pdf/pdf_reader.dart';
import 'package:nyan_read/modules/reader/reader_engine/pdf/pdf_text_source.dart';
import 'package:nyan_read/modules/reader/reader_engine/reader_engine.dart';
import 'package:nyan_read/modules/reader/widgets/text_selection_menu.dart';

const _channel = MethodChannel('io.scer.pdf_renderer');

/// Ten characters a line, each a tenth of the page wide and high.
PdfTextPage _page(String text) => PdfTextPage(text, [
      for (var i = 0; i < text.length; i++)
        Rect.fromLTWH((i % 10) / 10, (i ~/ 10) / 10, .1, .1),
    ]);

class _Source implements PdfTextSource {
  bool closed = false;
  List<PdfOutlineEntry> entries = [
    (title: 'Preface', page: 2),
    (title: 'One', page: 3),
  ];

  @override
  Future<List<PdfOutlineEntry>> outline() async => entries;
  @override
  Future<PdfTextPage?> page(int index) async =>
      _page('hello world and page $index');
  @override
  Future<void> close() async => closed = true;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test('characters, words and lines of a page', () {
    final page = _page('ab cd, efgh中文');
    expect(page.charAt(const Offset(.35, .05)), 3);
    expect(page.charAt(const Offset(.35, .9), reach: .05), isNull);
    expect(page.wordAt(8), (7, 11));
    expect(page.wordAt(11), (11, 12));
    final lines = page.lineRects(8, 12);
    expect(lines, hasLength(2));
    expect(lines.first.left, closeTo(.8, 1e-9));
    expect(lines.last.right, closeTo(.2, 1e-9));
  });

  // The engine's futures live in the test zone; only pumping completes them.
  Future<T> settle<T>(WidgetTester tester, Future<T> future) async {
    T? result;
    var done = false;
    future.then((value) {
      result = value;
      done = true;
    });
    for (var i = 0; i < 50 && !done; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump();
    }
    expect(done, isTrue);
    return result as T;
  }

  Future<(PdfReaderEngine, _Source)> mount(WidgetTester tester,
      {List<PdfOutlineEntry>? outline, Color canvas = Colors.white}) async {
    final png =
        Uint8List.fromList(img.encodePng(img.Image(width: 1500, height: 2000)));
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel,
        (call) async {
      return switch (call.method) {
        'open.document.file' => {'id': 'text', 'pagesCount': 12},
        'open.page' => {'id': 'p', 'width': 150, 'height': 200},
        'render' => {'width': 1500, 'height': 2000, 'data': png},
        _ => null,
      };
    });
    addTearDown(() => binding.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null));
    final source = _Source();
    if (outline != null) source.entries = outline;
    final engine = PdfReaderEngine(
      Book(id: 'p', title: 'P', author: '', filePath: 'p.pdf', format: 'pdf'),
      openText: (_) async => source,
    );
    engine.setConfig(ReaderConfig(
      backgroundColor: canvas,
      textColor: canvas == Colors.white ? Colors.black : Colors.white,
      fontSize: 18,
      lineHeight: 1.5,
    ));
    await engine.initialize();
    await tester.pumpWidget(MaterialApp(
      theme: themePresets[ThemePreset.creamLight]!.themeData,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Builder(builder: engine.buildReader)),
    ));
    for (var i = 0;
        i < 100 && find.byType(PdfPageOverlay).evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pump(const Duration(milliseconds: 400));
    return (engine, source);
  }

  testWidgets('outline becomes the chapter list; without one, page marks',
      (tester) async {
    var (engine, source) = await mount(tester);
    var chapters = await settle(tester, engine.getChapters());
    expect(chapters.map((c) => (c.title, c.locator.pageNumber, c.isSynthetic)),
        [('Preface', 2, false), ('One', 3, false)]);
    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
    for (var i = 0; i < 20 && !source.closed; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump();
    }
    expect(source.closed, isTrue);

    (engine, source) = await mount(tester, outline: const []);
    chapters = await settle(tester, engine.getChapters());
    expect(chapters.map((c) => (c.locator.pageNumber, c.isSynthetic)),
        [(1, true), (11, true)]);
    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
  });

  testWidgets('search goes through the pages', (tester) async {
    final (engine, _) = await mount(tester);
    final hits = await settle(
        tester, engine.search('page 7').expand((batch) => batch).toList());
    expect(hits.map((h) => (h.position.pageNumber, h.index)), [(8, 7)]);
    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
  });

  testWidgets(
      'long press selects a word, the menu highlights it, a tap opens it',
      (tester) async {
    final (engine, _) = await mount(tester);
    final made = <(int, int, int, String)>[];
    final tapped = <String>[];
    engine.configureInteractions(
      onTextHighlighted: (page, start, end, text, color) =>
          made.add((page, start, end, text)),
      onHighlightTapped: (h) => tapped.add(h.id),
    );
    final page = tester.getRect(find.byType(PdfPageOverlay));
    Offset at(double x, double y) =>
        page.topLeft + Offset(page.width * x, page.height * y);

    await tester.longPressAt(at(.75, .05)); // the "o" of "world"
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TextSelectionMenu), findsOneWidget);
    await tester.tap(find
        .descendant(
            of: find.byType(TextSelectionMenu), matching: find.byType(InkWell))
        .last);
    await tester.pump();
    expect(made, [(0, 6, 11, 'world')]);
    expect(find.byType(TextSelectionMenu), findsNothing);
    expect(engine.getParagraphText(0), startsWith('hello world'));

    engine.setHighlights([
      Highlight(
        id: 'h',
        bookId: 'p',
        paragraphIndex: 0,
        startOffset: 6,
        endOffset: 11,
        selectedText: 'world',
        colorCode: HighlightColors.yellow,
        createdAt: DateTime(2026),
      ),
    ]);
    await tester.pump();
    await tester.pump();
    await tester.tapAt(at(.75, .05));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tapped, ['h']);
    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
  });

  testWidgets('dragging the end handle over lines keeps the start',
      (tester) async {
    final (engine, _) = await mount(tester);
    final made = <(int, int)>[];
    engine.configureInteractions(
      onTextHighlighted: (page, start, end, text, color) =>
          made.add((start, end)),
      onHighlightTapped: (_) {},
    );
    final page = tester.getRect(find.byType(PdfPageOverlay));
    Offset at(double x, double y) =>
        page.topLeft + Offset(page.width * x, page.height * y);
    await tester.longPressAt(at(.05, .05)); // "hello", 0-5
    await tester.pump(const Duration(milliseconds: 100));

    final drag = await tester.startGesture(at(.5, .1) + const Offset(4, 10));
    for (final y in [.15, .2, .25]) {
      await drag.moveTo(at(.35, y) + const Offset(0, 22));
      await tester.pump();
    }
    await drag.up();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find
        .descendant(
            of: find.byType(TextSelectionMenu), matching: find.byType(InkWell))
        .last);
    expect(made.single, (0, 22));
    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
  });

  testWidgets('only a dark canvas inverts the page', (tester) async {
    for (final (canvas, filtered) in [
      (Colors.white, findsNothing),
      (const Color(0xFF242424), findsOneWidget),
    ]) {
      final (engine, _) = await mount(tester, canvas: canvas);
      expect(
          find.descendant(
              of: find.byType(PdfPageOverlay),
              matching: find.byType(ColorFiltered)),
          filtered);
      await tester.pumpWidget(const SizedBox.shrink());
      engine.dispose();
      await tester.pump();
    }
  });
}
