/// AGENTS.md §4.3: "reading now" shows cover, title, chapter and progress,
/// and folds.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/theme/nyan_colors.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/core/ui/components/nyan_book_cover.dart';
import 'package:nyan_read/core/ui/components/nyan_continue_reading_card.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    bool collapsed = false,
    String? chapter = '第十二章 渡口',
    VoidCallback? onContinue,
    VoidCallback? onToggle,
  }) =>
      tester.pumpWidget(MaterialApp(
        theme: readerThemeData(NyanColors.paperLight),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('zh'),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: NyanContinueReadingCard(
              book: Book(
                id: '1',
                title: '瓦尔登湖畔',
                author: '某位作者',
                format: 'txt',
                currentProgress: 0.42,
              ),
              chapter: chapter,
              collapsed: collapsed,
              onContinue: onContinue,
              onToggleCollapse: onToggle,
            ),
          ),
        ),
      ));

  testWidgets('shows cover, title, chapter and progress, not the author',
      (tester) async {
    await pump(tester, onContinue: () {}, onToggle: () {});
    expect(find.byType(NyanBookCover), findsOneWidget);
    for (final text in ['正在读', '瓦尔登湖畔', '第十二章 渡口', '42%']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('某位作者'), findsNothing);
  });

  testWidgets('folded: one line without the chapter', (tester) async {
    await pump(tester, onContinue: () {}, onToggle: () {});
    final tall = tester.getSize(find.byType(NyanContinueReadingCard)).height;
    await pump(tester, collapsed: true, onContinue: () {}, onToggle: () {});
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(NyanContinueReadingCard)).height,
        lessThan(tall / 1.5));
    expect(find.text('瓦尔登湖畔'), findsOneWidget);
    expect(find.text('第十二章 渡口'), findsNothing);
  });

  testWidgets('a tap goes on reading, the caret folds', (tester) async {
    final log = <String>[];
    await pump(tester,
        onContinue: () => log.add('read'), onToggle: () => log.add('fold'));
    await tester.tap(find.text('瓦尔登湖畔'));
    await tester.tap(find.byIcon(NyanIcons.chevronUp));
    expect(log, ['read', 'fold']);
    expect(tester.getSize(find.byType(IconButton)).shortestSide,
        greaterThanOrEqualTo(44));
  });

  testWidgets('out of use, nothing in it moves', (tester) async {
    await pump(tester, onContinue: () {}, onToggle: () {});
    Rect at(String text) => tester.getRect(find.text(text));
    final before = [at('瓦尔登湖畔'), at('42%')];
    await pump(tester);
    expect([at('瓦尔登湖畔'), at('42%')], before);
  });
}
