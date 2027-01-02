/// Audit P2-15 follow-up: when the DB read fails, the notes / bookmarks pages
/// must show an error state — and a header that does not claim "0 saved".
/// A swiped card can be brought back (§4.1.7).
library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/highlight.dart';
import 'package:nyan_read/core/services/database_service.dart';
import 'package:nyan_read/core/services/riverpod_providers.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/modules/bookmark/bookmark_list_page.dart';
import 'package:nyan_read/modules/notes/notes_list_page.dart';
import 'package:nyan_read/modules/reader/reader_engine/reader_engine.dart';

class _FlakyDb extends DatabaseService {
  bool failing = true;

  @override
  Future<List<Map<String, dynamic>>> getBookmarks(String bookId) async {
    if (failing) throw StateError('db locked');
    return const [];
  }

  @override
  Future<List<Map<String, dynamic>>> getHighlights(String bookId) async {
    if (failing) throw StateError('db locked');
    return const [];
  }
}

/// Keeps rows the way the tables do: a write replaces the row of the same id.
class _MemoryDb extends DatabaseService {
  final highlights = <String, Map<String, dynamic>>{};
  final bookmarks = <String, Map<String, dynamic>>{};
  bool failing = false;

  void _check() {
    if (failing) throw StateError('db locked');
  }

  @override
  Future<List<Map<String, dynamic>>> getHighlights(String bookId) async =>
      [...highlights.values];
  @override
  Future<void> insertHighlight(Map<String, dynamic> row) async {
    _check();
    highlights[row['id'] as String] = row;
  }

  @override
  Future<void> deleteHighlight(String id) async {
    _check();
    highlights.remove(id);
  }

  @override
  Future<List<Map<String, dynamic>>> getBookmarks(String bookId) async =>
      [...bookmarks.values];
  @override
  Future<void> insertBookmark(Map<String, dynamic> row) async {
    _check();
    bookmarks[row['id'] as String] = row;
  }

  @override
  Future<void> deleteBookmark(String id) async {
    _check();
    bookmarks.remove(id);
  }
}

/// The test font is too wide for the English label behind a swiped card.
const _zh = Locale('zh');

_MemoryDb _filledDb() {
  final db = _MemoryDb();
  for (var i = 0; i < 3; i++) {
    final highlight = Highlight(
      id: 'h$i',
      bookId: 'b',
      paragraphIndex: i,
      startOffset: 2,
      endOffset: 9,
      selectedText: 'excerpt $i',
      colorCode: HighlightColors.pink,
      note: 'note $i',
      // Newest first on the page: 0, 1, 2.
      createdAt: DateTime(2026, 12, 20, 12 - i),
      updatedAt: DateTime(2026, 12, 21),
      preContext: 'pre',
      postContext: 'post',
      isHealed: 1,
    );
    db.highlights[highlight.id] = highlight.toMap();
    db.bookmarks['m$i'] = {
      'id': 'm$i',
      'book_id': 'b',
      'page_index': 0,
      'position_type': 'txt',
      'position_payload': ReadingPosition(paragraphIndex: i).toJson(),
      'content_snippet': 'snippet $i',
      'note': null,
      'created_at': DateTime(2026, 12, 20, 12).millisecondsSinceEpoch,
    };
  }
  return db;
}

Future<void> _swipe(WidgetTester tester, String text) async {
  await tester.drag(find.text(text), const Offset(-600, 0));
  await tester.pumpAndSettle();
}

List<double> _tops(WidgetTester tester, String prefix) => [
      for (var i = 0; i < 3; i++) tester.getTopLeft(find.text('$prefix $i')).dy
    ];

Future<void> _pump(WidgetTester tester, DatabaseService db, Widget page,
    {Locale? locale}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseServiceRpProvider.overrideWithValue(db)],
      child: MaterialApp(
        theme: themePresets[ThemePreset.creamLight]!.themeData,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('bookmarks: failed read shows error, no "0 bookmarks", Retry works',
      (tester) async {
    final db = _FlakyDb();
    await _pump(
      tester,
      db,
      const BookmarkListPage(bookId: 'b', bookTitle: 'T'),
    );

    expect(find.text("Couldn't load bookmarks"), findsOneWidget);
    expect(find.textContaining('0 bookmarks'), findsNothing);
    expect(find.text('No bookmarks yet'), findsNothing);

    db.failing = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load bookmarks"), findsNothing);
    expect(find.textContaining('0 bookmarks'), findsOneWidget);
    expect(find.text('No bookmarks yet'), findsOneWidget);
  });

  testWidgets('notes: failed read shows error, no "0 highlights", Retry works',
      (tester) async {
    final db = _FlakyDb();
    await _pump(
      tester,
      db,
      const NotesListPage(bookId: 'b', bookTitle: 'T'),
    );

    expect(find.text("Couldn't load highlights"), findsOneWidget);
    expect(find.text('Highlights & Notes'), findsOneWidget);
    expect(find.textContaining('0 highlights'), findsNothing);
    expect(find.text('No highlights yet'), findsNothing);

    db.failing = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load highlights"), findsNothing);
    expect(find.textContaining('0 highlights'), findsOneWidget);
    expect(find.text('No highlights yet'), findsOneWidget);
  });

  for (final (name, page, prefix, one, two) in [
    (
      'notes',
      const NotesListPage(bookId: 'b', bookTitle: 'T') as Widget,
      'excerpt',
      '已删除高亮',
      '已删除 2 条高亮'
    ),
    (
      'bookmarks',
      const BookmarkListPage(bookId: 'b', bookTitle: 'T') as Widget,
      'snippet',
      '已删除书签',
      '已删除 2 个书签'
    ),
  ]) {
    Map<String, Map<String, dynamic>> rows(_MemoryDb db) =>
        name == 'notes' ? db.highlights : db.bookmarks;

    testWidgets('$name: one undo brings back every swiped card',
        (tester) async {
      final db = _filledDb();
      final before = {...rows(db)};
      await _pump(tester, db, page, locale: _zh);
      final tops = _tops(tester, prefix);

      await _swipe(tester, '$prefix 0');
      expect(find.text(one), findsOneWidget);
      await _swipe(tester, '$prefix 1');
      expect(find.text(two), findsOneWidget);
      expect(rows(db), hasLength(1));

      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      expect(rows(db), before);
      expect(_tops(tester, prefix), tops);
      expect(find.text('撤销'), findsNothing);
    });

    testWidgets('$name: an expired message takes its undo along',
        (tester) async {
      final db = _filledDb();
      await _pump(tester, db, page, locale: _zh);
      await _swipe(tester, '$prefix 0');
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(find.text('撤销'), findsNothing);

      await _swipe(tester, '$prefix 1');
      expect(find.text(one), findsOneWidget);
      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      expect(rows(db), hasLength(2));
      expect(find.text('$prefix 0'), findsNothing);
    });

    testWidgets('$name: a failed delete or undo loses nothing',
        (tester) async {
      final db = _filledDb();
      final before = {...rows(db)};
      await _pump(tester, db, page, locale: _zh);
      db.failing = true;
      await _swipe(tester, '$prefix 1');
      expect(find.textContaining('失败，请重试'), findsOneWidget);
      expect(find.textContaining('db locked'), findsNothing);
      expect(find.text('$prefix 1'), findsOneWidget);

      db.failing = false;
      await _swipe(tester, '$prefix 1');
      db.failing = true;
      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      expect(find.text('撤销失败，请重试'), findsOneWidget);
      db.failing = false;
      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      expect(rows(db), before);
      expect(find.text('$prefix 1'), findsOneWidget);
    });

    testWidgets('$name: leaving the page ends the undo', (tester) async {
      final db = _filledDb();
      await _pump(
        tester,
        db,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => page)),
            child: const Text('open'),
          ),
        ),
        locale: _zh,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await _swipe(tester, '$prefix 0');
      await tester.tap(find.byIcon(NyanIcons.back));
      await tester.pump();
      // Still fading out: a tap now must not write behind the reader's back.
      await tester.tap(find.text('撤销'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('撤销'), findsNothing);
      expect(rows(db), hasLength(2));
    });
  }

  testWidgets('notes: deleting in the dialog asks first and offers no undo',
      (tester) async {
    final db = _filledDb();
    await _pump(tester, db, const NotesListPage(bookId: 'b', bookTitle: 'T'),
        locale: _zh);
    await tester.longPress(find.text('excerpt 0'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('删除高亮'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除').last);
    await tester.pumpAndSettle();
    expect(db.highlights, hasLength(2));
    expect(find.text('撤销'), findsNothing);
  });

  testWidgets('notes: the pencil opens the editor', (tester) async {
    await _pump(
      tester,
      _filledDb(),
      NotesListPage(
          bookId: 'b', bookTitle: 'T', onJumpToHighlight: (_) {}),
      locale: _zh,
    );
    final pencil = find.byTooltip('编辑笔记').first;
    expect(tester.getSize(pencil).shortestSide, greaterThanOrEqualTo(44));
    await tester.tap(pencil);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
  });

  for (final fromReader in [true, false]) {
    testWidgets(
        'notes: a tap ${fromReader ? 'goes back to the text' : 'edits when there is no text to go to'}',
        (tester) async {
      Object? result;
      await _pump(
        tester,
        _filledDb(),
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = 
                await Navigator.of(context).push<Object?>(
              MaterialPageRoute<Object?>(
                builder: (_) => NotesListPage(
                  bookId: 'b',
                  bookTitle: 'T',
                  onJumpToHighlight: fromReader ? (_) {} : null,
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
        locale: _zh,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('excerpt 1'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), fromReader ? findsNothing : findsOneWidget);
      expect(result, fromReader ? isA<Highlight>() : isNull);
    });
  }

  testWidgets('a screen reader can delete without the swipe', (tester) async {
    final semantics = tester.ensureSemantics();
    final db = _filledDb();
    await _pump(
        tester, db, const BookmarkListPage(bookId: 'b', bookTitle: 'T'),
        locale: _zh);
    tester.semantics.customAction(
      find.semantics.byAction(SemanticsAction.customAction).first,
      const CustomSemanticsAction(label: '删除'),
    );
    await tester.pumpAndSettle();
    expect(db.bookmarks, hasLength(2));
    expect(find.text('撤销'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('hint, day and card are read out one by one', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(
        tester, _filledDb(), const BookmarkListPage(bookId: 'b', bookTitle: 'T'),
        locale: _zh);
    expect(tester.getSemantics(find.text('2026.12.20')).label, '2026.12.20');
    expect(tester.getSemantics(find.text('snippet 0')).label,
        allOf(contains('snippet 0'), isNot(contains('2026'))));
    expect(tester.getSemantics(find.textContaining('左滑删除')).label,
        isNot(contains('snippet')));
    semantics.dispose();
  });
}
