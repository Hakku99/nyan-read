/// The edit page saves what was typed, refuses an empty title, and fits a
/// narrow phone; the tag sheet counts text that was typed but not submitted.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/services/feature_manager.dart';
import 'package:nyan_read/core/services/privacy_screen_service.dart';
import 'package:nyan_read/core/services/riverpod_providers.dart';
import 'package:nyan_read/core/theme/theme_presets.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:nyan_read/modules/bookshelf/book_edit_page.dart';
import 'package:nyan_read/modules/bookshelf/bookshelf_view_model.dart';
import 'package:nyan_read/modules/bookshelf/bookshelf_view_model_provider.dart';
import 'package:nyan_read/modules/bookshelf/widgets/book_tags_sheet.dart';

class _FakeVm extends Fake with ChangeNotifier implements BookshelfViewModel {
  Book? saved;
  @override
  Future<void> updateBookDetails(Book book) async => saved = book;
}

void main() {
  Future<BuildContext> pump(WidgetTester tester, _FakeVm vm) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late BuildContext home;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        bookshelfViewModelRpProvider.overrideWithValue(vm),
        featureManagerRpProvider.overrideWithValue(FeatureManager()),
        privacyScreenRpProvider
            .overrideWithValue(PrivacyScreenService(nativeEnabled: false)),
      ],
      child: MaterialApp(
        theme: themePresets[ThemePreset.creamLight]!.themeData,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: (context) {
          home = context;
          return const Scaffold();
        }),
      ),
    ));
    return home;
  }

  testWidgets('saves the title and author', (tester) async {
    final vm = _FakeVm();
    final home = await pump(tester, vm);
    final book = Book(
        id: 'a', title: 'Old', author: 'Unknown', filePath: '/a', format: 'txt');
    final result = Navigator.of(home).push<Book>(
        MaterialPageRoute(builder: (_) => BookEditPage(book: book)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '  ');
    await tester.scrollUntilVisible(find.text('Save'), 100,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(vm.saved, isNull);

    await tester.enterText(find.byType(TextField).first, ' New ');
    await tester.enterText(find.byType(TextField).last, 'Someone');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect((vm.saved!.title, vm.saved!.author), ('New', 'Someone'));
    expect((await result)!.title, 'New');
  });

  testWidgets('leaving with a change asks first', (tester) async {
    final home = await pump(tester, _FakeVm());
    final book =
        Book(id: 'a', title: 'Old', author: 'X', filePath: '/a', format: 'txt');
    void open() => unawaited(Navigator.of(home)
        .push(MaterialPageRoute(builder: (_) => BookEditPage(book: book))));

    open();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(BookEditPage), findsNothing);

    open();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'New');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('New'), findsWidgets);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(BookEditPage), findsNothing);
  });

  testWidgets('tag sheet returns ticked and typed tags', (tester) async {
    final home = await pump(tester, _FakeVm());
    final result = showBookTagsSheet(
        context: home, known: const ['a', 'b'], selected: {'a'});
    await tester.pumpAndSettle();
    await tester.tap(find.text('a'));
    await tester.tap(find.text('b'));
    await tester.enterText(find.byType(TextField), ' c ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(await result, {'b', 'c'});
  });
}
