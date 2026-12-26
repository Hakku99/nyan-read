/// Book management: tags, finished status, edits, their filters, the v10
/// migration, and what a restore brings back.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/services/bookshelf_preferences_service.dart';
import 'package:nyan_read/core/services/database_service.dart';
import 'package:nyan_read/core/utils/book_cover_store.dart';
import 'package:nyan_read/modules/bookshelf/bookshelf_view_model.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory temp;
  late DatabaseService db;
  late BookshelfViewModel vm;
  late BookshelfPreferencesService prefs;

  Book book(String id, {String title = 'T', int? openedAt}) => Book(
        id: id,
        title: title,
        author: 'A',
        filePath: '/$id.txt',
        format: 'txt',
        lastReadAt: openedAt,
      );

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('nyan_books');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => temp.path);
    SharedPreferences.setMockInitialValues({});
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await databaseFactory.setDatabasesPath(temp.path);
    db = DatabaseService();
    prefs = BookshelfPreferencesService();
    await prefs.initialize();
    await BookCoverStore.initialize();
  });

  tearDown(() async {
    await (await db.database).close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await temp.delete(recursive: true);
  });

  Future<void> openShelf(List<Book> books) async {
    for (final b in books) {
      await db.insertBook(b.toMap());
    }
    vm = BookshelfViewModel(db, prefs);
    await vm.loadBooks();
  }

  Book shelved(String id) => vm.publicBooks.singleWhere((b) => b.id == id);

  test('finished books leave the reading filter and Continue Reading',
      () async {
    await openShelf([book('a', openedAt: 1), book('b', openedAt: 2)]);
    await vm.setFinished([shelved('a')], true);
    List<String> ids(ShelfStatusFilter f) => [
          for (final b in BookshelfViewModel.filterBooksByStatus(
              vm.publicBooks, f))
            b.id
        ];
    expect(ids(ShelfStatusFilter.finished), ['a']);
    expect(ids(ShelfStatusFilter.reading), ['b']);
    await vm.setFinished([shelved('a')], false);
    expect(ids(ShelfStatusFilter.finished), isEmpty);
  });

  test('only the session that reaches the end asks about finishing', () {
    Book at(double progress, {int? finished}) => Book.fromMap({
          ...book('a').toMap(),
          'current_progress': progress,
          'finished_at': finished,
        });
    const asks = BookshelfViewModel.reachedEnd;
    expect(asks(at(0.5), at(0.98)), isTrue);
    expect(asks(at(0.99), at(1)), isFalse);
    expect(asks(at(0.5), at(0.97)), isFalse);
    expect(asks(at(0.5), at(1, finished: 1)), isFalse);
  });

  test('bulk tag edits keep the tags the books did not share', () async {
    await openShelf([book('a'), book('b')]);
    await vm.updateTags([shelved('a')], {}, {'x', 'own'});
    await vm.updateTags([shelved('b')], {}, {'x'});
    await vm.updateTags([shelved('a'), shelved('b')], {'x'}, {'y'});
    expect(shelved('a').tags, ['own', 'y']);
    expect(shelved('b').tags, ['y']);
    expect(vm.tagsFor(isPrivate: false), ['own', 'y']);
    expect(vm.tagsFor(isPrivate: true), isEmpty);

    vm.toggleTagFilter(isPrivate: false, tag: 'own');
    expect([for (final b in vm.visiblePublicBooks) b.id], ['a']);
    // Removing the last use of the active tag shows the whole shelf again.
    await vm.updateTags([shelved('a')], {'own'}, {});
    expect(vm.visiblePublicBooks, hasLength(2));
  });

  test('an edited book keeps its cover until no book uses it', () async {
    await openShelf([book('a')]);
    final source = File(p.join(temp.path, 'in.png'))
      ..writeAsBytesSync(img.encodePng(img.Image(width: 1000, height: 1500)));
    final name = await BookCoverStore.save('a', source.path);
    await vm.updateBookDetails(shelved('a')
        .copyWith(title: 'New', author: 'B', coverPath: () => name));
    final edited = shelved('a');
    expect((edited.title, edited.author), ('New', 'B'));
    final cover = BookCoverStore.fileFor(edited)!;
    expect(img.decodeImage(cover.readAsBytesSync())!.height, 720);
    await BookCoverStore.sweepOrphans([name]);
    expect(cover.existsSync(), isTrue);
    await BookCoverStore.sweepOrphans([null]);
    expect(cover.existsSync(), isFalse);
    source.writeAsStringSync('not a picture');
    await expectLater(
        BookCoverStore.save('a', source.path), throwsFormatException);
  });

  test('a v9 database gains the columns without losing rows', () async {
    await openShelf([book('a', title: 'Kept')]);
    final file = (await db.database).path;
    final raw = await db.database;
    await raw.execute('ALTER TABLE books DROP COLUMN finished_at');
    await raw.execute('ALTER TABLE books DROP COLUMN tags');
    await raw.execute('PRAGMA user_version = 9');
    await raw.close();
    db = DatabaseService();
    final upgraded = await db.database;
    expect(upgraded.path, file);
    final row = (await upgraded.query('books')).single;
    expect(row['title'], 'Kept');
    expect(row, containsPair('finished_at', null));
    expect(row, containsPair('tags', null));
  });

  test('restore brings back edits, tags and finished', () async {
    await openShelf([book('a', title: 'file_name')]);
    await db.updateBook('a', {'content_signature': 'S', 'last_read_at': 5});
    final backup = {
      ...book('z', title: 'Edited', openedAt: 9).toMap(),
      'content_signature': 'S',
      'finished_at': 7,
      'tags': '["x"]',
      'highlights': const [],
      'bookmarks': const [],
    };
    await db.restoreDataBatch({
      'books': [backup]
    });
    await vm.loadBooks();
    final restored = shelved('a');
    expect(restored.title, 'Edited');
    expect(restored.finishedAt, 7);
    expect(restored.tags, ['x']);

    // An older backup must not undo a later rename or later tags.
    await db.updateBook('a', {'title': 'Later', 'last_read_at': 20});
    await db.restoreDataBatch({
      'books': [
        {...backup, 'tags': '["old"]'}
      ]
    });
    await vm.loadBooks();
    expect((shelved('a').title, shelved('a').tags.single), ('Later', 'x'));
  });
}
