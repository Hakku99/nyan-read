/// Covers out of the books themselves: opened once, one at a time, only while
/// wanted, and gone with the book.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/book.dart';
import 'package:nyan_read/core/utils/book_cover_cache.dart';
import 'package:nyan_read/core/utils/book_source_access.dart';
import 'package:nyan_read/core/utils/own_book_covers.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  final opened = <String>[];
  final jpeg = Uint8List.fromList([1, 2, 3]);

  Book book(String id, {String? uri}) => Book(
        id: id,
        title: id,
        author: '',
        format: 'epub',
        sourceLocator: uri ?? p.join(dir.path, '$id.epub'),
        sourceType:
            uri == null ? BookSourceType.filePath : BookSourceType.androidContentUri,
        contentSignature: 'sig-$id',
      );
  Future<File?> load(Book b) => OwnBookCovers.load(b, isWanted: () => true);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('nyan_own_covers');
    BookCoverCache.cacheRoot = () async => dir;
    BookSourceAccess.cacheRoot = () async => dir;
    OwnBookCovers.reset();
    opened.clear();
    OwnBookCovers.extractor = (path) async {
      opened.add(p.basenameWithoutExtension(path));
      return path.contains('none') ? null : jpeg;
    };
  });
  tearDown(() => dir.delete(recursive: true));

  test('a book is opened once, also when it has no cover', () async {
    expect(await (await load(book('a')))!.readAsBytes(), jpeg);
    expect(await load(book('none')), isNull);
    // As after a restart.
    OwnBookCovers.reset();
    expect(await load(book('a')), isNotNull);
    expect(await load(book('none')), isNull);
    expect(opened, ['a', 'none']);
  });

  test('a source that cannot be read is tried again next time', () async {
    OwnBookCovers.extractor = (_) async => throw const FileSystemException();
    expect(await load(book('a')), isNull);
    OwnBookCovers.reset();
    OwnBookCovers.extractor = (_) async => jpeg;
    expect(await load(book('a')), isNotNull);
  });

  test('one at a time, and not for a cover scrolled past', () async {
    final gate = Completer<void>();
    var running = 0, most = 0;
    OwnBookCovers.extractor = (path) async {
      most = ++running > most ? running : most;
      opened.add(p.basenameWithoutExtension(path));
      await gate.future;
      running--;
      return jpeg;
    };
    var wanted = true;
    final a = load(book('a'));
    final b = OwnBookCovers.load(book('b'), isWanted: () => wanted);
    final c = load(book('c'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    wanted = false;
    gate.complete();
    expect(await a, isNotNull);
    expect(await b, isNull);
    expect(await c, isNotNull);
    expect(opened, ['a', 'c']);
    expect(most, 1);
    // Not taken for a book without a cover.
    wanted = true;
    expect(await load(book('b')), isNotNull);
  });

  test('looking for a cover leaves no copy of the book', () async {
    final real = BookSourceAccess.copyUri;
    addTearDown(() => BookSourceAccess.copyUri = real);
    final copy = File(p.join(dir.path, 'copy.epub'));
    BookSourceAccess.copyUri = (_, {required extension}) async {
      await copy.writeAsBytes([0]);
      return copy.path;
    };
    expect(await load(book('a', uri: 'content://x')), isNotNull);
    expect(copy.existsSync(), isFalse);
    expect(Directory(p.join(dir.path, BookSourceAccess.copyCacheDirName)).existsSync(),
        isFalse);
  });

  test('covers go with their books', () async {
    final file = await load(book('a'));
    final other = await load(book('b'));
    await OwnBookCovers.forget(['a']);
    expect(file!.existsSync(), isFalse);
    expect(OwnBookCovers.isKnown('a'), isFalse);
    await BookCoverCache.sweepOrphans(['c']);
    expect(other!.existsSync(), isFalse);
  });

  test('only EPUBs are asked: the first page of a PDF may be text', () {
    expect(OwnBookCovers.mayHaveOne(book('a')), isTrue);
    for (final format in ['pdf', 'txt']) {
      expect(
          OwnBookCovers.mayHaveOne(
              Book(id: 'x', title: '', author: '', format: format)),
          isFalse);
    }
  });
}
