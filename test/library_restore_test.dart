/// Moving to a new device: what an export carries, and how the books come back
/// from a folder that is searched by content.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/services/backup_recovery_service.dart';
import 'package:nyan_read/core/services/database_service.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:nyan_read/core/utils/book_cover_store.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory temp;
  late DatabaseService db;
  late ReaderPreferencesService prefs;
  late BackupRecoveryService service;

  Future<void> openDevice(String name) async {
    final home = await Directory(p.join(temp.path, name)).create();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => home.path);
    SharedPreferences.setMockInitialValues({});
    await databaseFactory.setDatabasesPath(home.path);
    db = DatabaseService();
    prefs = ReaderPreferencesService();
    await prefs.initialize();
    await BookCoverStore.initialize();
    service = BackupRecoveryService(db, prefs);
  }

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('nyan_restore');
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await openDevice('old');
  });

  tearDown(() async {
    await (await db.database).close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await temp.delete(recursive: true);
  });

  Book book(String id, {bool isPrivate = false, String? signature}) => Book(
        id: id,
        title: 'Title $id',
        author: 'Author',
        filePath: 'content://old/$id',
        format: 'txt',
        isPrivate: isPrivate,
        contentSignature: signature ?? 'sig-$id',
        currentProgress: 0.4,
        lastReadAt: 100,
        addedAt: 5,
        tags: const ['tag'],
      );

  Map<String, Object?> file(String signature) =>
      {'uri': 'content://new/$signature', 'name': 'renamed.TXT'};

  /// A search in which a file's signature is the end of its URI.
  Future<RestoreResult> search(
    Map<String, dynamic> backup,
    RestoreResult previous,
    List<String> signatures, {
    bool Function(int checked)? cancelWhen,
  }) {
    var checked = 0;
    return service.restoreFromFolder(
      backup,
      previous: previous,
      documents: [for (final s in signatures) file(s)],
      isCancelled: () => cancelWhen?.call(checked) ?? false,
      onProgress: (current) => checked = current,
      signatureOf: (uri, _) async => uri.split('/').last,
    );
  }

  Map<String, dynamic> backupOf(List<Book> books) => {
        'books': [for (final b in books) b.toMap()],
      };

  test('a new device gets books, notes, cover, encoding and settings back',
      () async {
    await db.insertBook(book('a').toMap());
    await db.insertBook(book('b', isPrivate: true).toMap());
    await (await db.database).insert('highlights', {
      'id': 'h',
      'book_id': 'a',
      'paragraph_index': 1,
      'start_offset': 0,
      'end_offset': 3,
      'selected_text': 'abc',
      'color_code': '#F2E58A',
      'note': 'mine',
    });
    final picture = File(p.join(temp.path, 'in.png'))
      ..writeAsBytesSync(img.encodePng(img.Image(width: 30, height: 40)));
    await db.updateBook(
        'a', {'cover_path': await BookCoverStore.save('a', picture.path)});
    await prefs.setTxtEncoding('a', TxtEncoding.big5);
    await prefs.setFontSize(23);
    await prefs.setPageTurnMode(PageTurnMode.tap);
    final export = await service.exportGlobalUserData();
    final backup =
        jsonDecode(File(export).readAsStringSync()) as Map<String, dynamic>;
    await (await db.database).close();

    await openDevice('new');
    final first = await service.restoreBackup(backup);
    expect((first.matched, first.unmatched), (0, 2));
    expect((prefs.fontSize, prefs.pageTurnMode), (23, PageTurnMode.tap));

    final result =
        await search(backup, first, ['other', 'sig-b', 'sig-a', 'sig-a']);
    expect((result.matched, result.written, result.unmatched), (2, 2, 0));
    expect(result.movedToPrivate, 1);
    expect(await service.missingBooks(backup), isEmpty);

    final books = {
      for (final row in await db.getAllBooks())
        row['content_signature']: Book.fromMap(row),
    };
    expect(books, hasLength(2));
    final a = books['sig-a']!;
    expect(a.id, isNot('a'));
    expect((a.title, a.format, a.currentProgress), ('Title a', 'txt', 0.4));
    expect((a.sourceType, a.sourceLocator),
        (BookSourceType.androidTreeUri, 'content://new/sig-a'));
    expect(a.tags, ['tag']);
    expect(a.addedAt, 5);
    expect(a.isPrivate, isFalse);
    expect(books['sig-b']!.isPrivate, isTrue);
    expect(BookCoverStore.fileFor(a)!.existsSync(), isTrue);
    expect(prefs.txtEncodingFor(a.id), TxtEncoding.big5);
    final note = (await db.getAllHighlights()).single;
    expect((note['book_id'], note['note']), (a.id, 'mine'));

    // Importing the same file once more adds nothing.
    final again = await service.restoreBackup(backup);
    expect((again.matched, again.unmatched), (2, 0));
    await search(backup, again, ['sig-a', 'sig-b']);
    expect(await db.getAllBooks(), hasLength(2));
  });

  test('cancelling keeps what was found and leaves the rest missing', () async {
    final backup = backupOf([book('a'), book('b'), book('c')]);
    final first = await service.restoreBackup(backup);
    final result = await search(backup, first, ['sig-a', 'sig-b', 'sig-c'],
        cancelWhen: (checked) => checked == 2);
    expect((result.written, result.unmatched), (2, 1));
    expect((await service.missingBooks(backup)).keys, ['sig-c']);
  });

  test('nothing found changes nothing', () async {
    final backup = backupOf([book('a')]);
    final first = await service.restoreBackup(backup);
    expect(await search(backup, first, ['x', 'y']), same(first));
    expect(await db.getAllBooks(), isEmpty);
  });

  test('a book that cannot be told apart yet is not added twice', () async {
    // The local copy has no signature so far; the restore matched its title.
    await db.insertBook(Book(
      id: 'local',
      title: 'Title a',
      author: '',
      filePath: 'content://x',
      format: 'txt',
    ).toMap());
    final backup = backupOf([book('a')]);
    expect((await service.restoreBackup(backup)).matched, 1);
    expect(await service.missingBooks(backup), isEmpty);
  });

  test('settings chosen on this device win, and damaged ones are ignored',
      () async {
    await prefs.setFontSize(20);
    await service.restoreBackup({
      'version': 2,
      'books': <Object>[],
      'settings': {
        'reader_font_size': 30.0,
        'reader_line_height': 'tall',
        'page_turn_mode': 99,
        'reader_warmth': double.nan,
        'reader_justify': true,
        'bookshelf_delete_files_on_remove': true,
      },
    });
    expect((prefs.fontSize, prefs.lineHeight), (20, 1.75));
    expect(prefs.pageTurnMode, PageTurnMode.swipe);
    expect(prefs.warmth, 0);
    expect(prefs.justify, isTrue);
    final stored = await SharedPreferences.getInstance();
    expect(stored.containsKey('bookshelf_delete_files_on_remove'), isFalse);
  });

  test('a damaged cover does not stop the restore', () async {
    final backup = backupOf([book('a'), book('b')]);
    (backup['books'] as List).first['cover_image'] = 'not base64!';
    await search(backup, await service.restoreBackup(backup), ['sig-a', 'sig-b']);
    expect(await db.getAllBooks(), hasLength(2));
  });
}
