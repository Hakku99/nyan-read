import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/book.dart';
import '../utils/book_cover_cache.dart';
import '../utils/book_cover_store.dart';
import '../utils/book_import_fingerprint.dart';
import '../utils/book_source_access.dart';
import '../utils/title_sort_key.dart';
import 'database_service.dart';
import 'reader_preferences_service.dart';

class BackupRecoveryService extends WidgetsBindingObserver {
  // Mechanism A: keep at most 3 healthy cold-backup snapshots on disk.
  static const int _maxBackups = 3;

  final DatabaseService _dbService;

  BackupRecoveryService(this._dbService, this._readerPreferences);

  final ReaderPreferencesService _readerPreferences;

  void init() {
    WidgetsBinding.instance.addObserver(this);
    debugPrint(
        '--- [BackupRecoveryService] Lifecycle observer registered; cold-backup system armed ---');
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      debugPrint(
          '--- [BackupRecoveryService] App paused: triggering consistent snapshot backup ---');
      // Intentional fire-and-forget: didChangeAppLifecycleState is a void
      // callback; the OS gives a brief pause window and we cannot await here.
      unawaited(_performColdBackup());
    }
  }

  /// Mechanism A: silent SQLite-consistent backup using `VACUUM INTO`.
  ///
  /// Unlike the previous raw triad copy (.db + .db-wal + .db-shm), SQLite's
  /// `VACUUM INTO` atomically incorporates all WAL pages and writes a single,
  /// fully-checkpointed output file.  The backup requires no sidecar files to
  /// be valid and is safe to produce while the database is open and writing.
  Future<void> _performColdBackup() async {
    try {
      final dbService = _dbService;

      // Skip backup when the DB file has never been created (first launch
      // before any book is opened).  Calling `database` here would create
      // an empty schema file, which is wasteful on a pause event.
      if (!await dbService.isDatabaseFilePresent()) {
        debugPrint(
            '--- [BackupRecoveryService] No DB file present; skipping backup ---');
        return;
      }

      final dbPath = await getDatabasesPath();
      final backupDir = Directory(join(dbPath, 'backups'));
      if (!backupDir.existsSync()) {
        backupDir.createSync(recursive: true);
      }

      // Millisecond epoch in the filename guarantees uniqueness even if two
      // pause events fire within the same second (e.g. rapid foreground/
      // background toggles during development).
      final snapshotPath = join(
          backupDir.path, 'nyan_read_${DateTime.now().millisecondsSinceEpoch}.db');

      await dbService.backupViaVacuumInto(snapshotPath);
      debugPrint(
          '--- [BackupRecoveryService] Consistent snapshot written: $snapshotPath ---');

      await _cleanupOldBackups(backupDir);
    } catch (e, stack) {
      debugPrint(
          '--- [BackupRecoveryService] _performColdBackup raised: $e\n$stack ---');
    }
  }

  /// Offloads directory scan and file deletions to a helper isolate.
  /// Only primitive strings cross the isolate boundary; logs are collected
  /// and replayed on the main isolate via debugPrint.
  Future<void> _cleanupOldBackups(Directory backupDir) async {
    try {
      final logs = await Isolate.run(
        () => _runCleanupOldBackupsInIsolate(backupDir.path, _maxBackups),
      );
      for (final line in logs) {
        debugPrint(line);
      }
    } catch (e) {
      debugPrint(
          '--- [BackupRecoveryService] Old-backup cleanup crashed: $e ---');
    }
  }

  /// Isolate worker: prune excess backups and remove legacy snapshot dirs.
  ///
  /// New-format backups are flat `.db` files (from `VACUUM INTO`); we keep
  /// the newest [maxBackups] of those.  Legacy snapshot directories from the
  /// old raw-triad-copy strategy are removed unconditionally as a one-time
  /// migration step — by the time cleanup runs, a fresh `VACUUM INTO`
  /// snapshot has already been written, so no backup coverage is lost.
  static List<String> _runCleanupOldBackupsInIsolate(
      String backupDirPath, int maxBackups) {
    final logs = <String>[];
    try {
      final backupDir = Directory(backupDirPath);
      if (!backupDir.existsSync()) return logs;

      // 1. Prune new-format flat .db files; keep the newest N.
      final flatFiles = backupDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.db'))
          .toList()
        ..sort(
            (a, b) => b.statSync().modified.compareTo(a.statSync().modified));

      for (var i = maxBackups; i < flatFiles.length; i++) {
        try {
          flatFiles[i].deleteSync();
          logs.add(
              '--- [BackupRecoveryService] Deleted stale snapshot: ${flatFiles[i].path} ---');
        } catch (e) {
          logs.add(
              '--- [BackupRecoveryService] Failed to delete stale snapshot: $e ---');
        }
      }

      // 2. Remove any legacy snapshot_<timestamp>/ triad directories left
      //    over from the old raw-copy strategy.  A successful VACUUM INTO
      //    snapshot has been written before cleanup runs, so this is safe.
      for (final entry in backupDir.listSync().whereType<Directory>()) {
        try {
          entry.deleteSync(recursive: true);
          logs.add(
              '--- [BackupRecoveryService] Removed legacy triad dir: ${entry.path} ---');
        } catch (e) {
          logs.add(
              '--- [BackupRecoveryService] Failed to remove legacy triad dir: $e ---');
        }
      }
    } catch (e) {
      logs.add(
          '--- [BackupRecoveryService] Old-backup cleanup aborted: $e ---');
    }
    return logs;
  }

  /// True when at least one book sits on the private shelf. The settings
  /// export flow gates on this: exports bundle every shelf (excluding
  /// private books would make restores silently lossy), so a locked private
  /// shelf must re-prove the PIN before export starts.
  Future<bool> hasPrivateBooks() async {
    final privateBooks = await _dbService.getBooks(isPrivate: true);
    return privateBooks.isNotEmpty;
  }

  /// 机制 B: 全局沙盒清道夫 (Global Cache Scavenger)
  /// 在后台 Isolate 中静默清除 getTemporaryDirectory() 下的 EPUB 解压碎片和孤儿缓存。
  /// 绝对不触碰 getApplicationDocumentsDirectory()，保护书库资产。
  /// 增加老化过滤：仅清除超过 24 小时的文件，避免误杀正常缓存。
  Future<void> runCacheScavenger() async {
    try {
      // 在主线程获取路径
      final tempDir = await getTemporaryDirectory();

      debugPrint('--- [Cache Scavenger] 启动全局临时碎片扫荡，目标沙盒: ${tempDir.path} ---');

      // 绞肉机隔离：将耗时的目录遍历和成百上千个小文件的物理删除推送至 Isolate
      await Isolate.run(() => cacheCleanupTask(tempDir.path));
    } catch (e, stack) {
      debugPrint('--- [Cache Scavenger] 清道夫防线崩溃: $e\n$stack ---');
    }
  }

  static const String exportFilePrefix = 'nyan_read_export_';

  /// Exported notes keep the book's name, so their folder marks them instead.
  static const String notesExportDirName = 'nyan_read_export_notes';

  /// Exports (reading data, diagnostic log) live in the temp dir until shared/saved. Share targets may
  /// read it after `share()` returns, so it can't be deleted right away; a
  /// previous session's export is always stale, so the scavenger removes it
  /// regardless of age.
  static bool _isExportFile(String path) {
    if (basename(dirname(path)) == notesExportDirName) return true;
    return basename(path).startsWith(exportFilePrefix);
  }

  /// 顶级方法，用于被 Isolate.run() 调用
  @visibleForTesting
  static void cacheCleanupTask(String tempDirPath) {
    try {
      final tempDir = Directory(tempDirPath);
      if (!tempDir.existsSync()) return;

      int deletedFilesCount = 0;
      int deletedSize = 0;
      final now = DateTime.now();

      // 同步遍历，避免在 Isolate 中产生过多 Future 微任务导致内存冲刷
      final entities = tempDir.listSync(recursive: true, followLinks: false);

      // On Android getTemporaryDirectory() and getApplicationCacheDirectory()
      // are the same cacheDir, so BookCoverCache's `covers/` lives under the
      // directory swept here. It has its own LRU cap; never age it out.
      // Same for the SAF copy cache (`book_copies/`, own 500 MB LRU).
      final coversPrefix = '${join(tempDirPath, BookCoverCache.dirName)}$separator';
      final copiesPrefix =
          '${join(tempDirPath, BookSourceAccess.copyCacheDirName)}$separator';

      for (final entity in entities) {
        if (entity is File &&
            !entity.path.startsWith(coversPrefix) &&
            !entity.path.startsWith(copiesPrefix)) {
          try {
            // 敌我识别：获取最后修改时间
            final lastModified = entity.lastModifiedSync();
            final differenceHours = now.difference(lastModified).inHours;

            // 仅清理老化超过 24 小时（24小时）的残留物
            if (differenceHours >= 24 || _isExportFile(entity.path)) {
              final size = entity.lengthSync();
              entity.deleteSync();
              deletedSize += size;
              deletedFilesCount++;
            }
          } catch (e) {
            // 忽略单文件删除失败（如文件正被底层持有关联或无权限）
          }
        }
      }

      final megabytes = (deletedSize / (1024 * 1024)).toStringAsFixed(2);
      debugPrint(
          '--- [Isolate Scavenger] 扫荡完成！共抹除 $deletedFilesCount 个临时碎片，释放 $megabytes MB 缓存空间 ---');
    } catch (e) {
      debugPrint('--- [Isolate Scavenger] 清理任务异常: $e ---');
    }
  }

  /// 机制 D: 全局资产结构化导出 (Data Portability)
  /// 正确架构：sqflite Platform Channel 只能在主线程调用。
  /// 主线程负责全量数据抓取，纯 Dart 的 jsonEncode + 文件写入才放入 Isolate。
  Future<String> exportGlobalUserData() async {
    final dbService = _dbService;
    final tempDir = await getTemporaryDirectory();

    // [主线程] 执行 3 次全量查询，消灭 N+1 风暴
    // Platform Channel (sqflite) 只能在主线程被安全调用
    final allBooksList = await dbService.getAllBooks();
    final allHighlightsList = await dbService.getAllHighlights();
    final allBookmarksList = await dbService.getAllBookmarks();

    debugPrint('--- [Export] 主线程数据抓取完成: ${allBooksList.length} 本书 ---');

    // 将纯 Dart 数据传入 Isolate，由其完成 CPU 密集型的序列化与 I/O
    final payload = _ExportPayload(
      tempDirPath: tempDir.path,
      books: allBooksList,
      coverPaths: {
        for (final book in allBooksList)
          if (BookCoverStore.fileNamed(book['cover_path'] as String?)
              case final file?)
            book['id'] as String: file.path,
      },
      txtEncodings: {
        for (final book in allBooksList)
          if (_readerPreferences.txtEncodingFor(book['id'] as String)
              case final encoding when encoding != TxtEncoding.auto)
            book['id'] as String: encoding.name,
      },
      settings: await _readerPreferences.exportSettings(),
      highlights: allHighlightsList,
      bookmarks: allBookmarksList,
    );
    return await Isolate.run(() => _heavyJsonSerializeTask(payload));
  }

  /// [Isolate 内部] 接收主线程传来的纯数据，完成序列化与文件写入
  /// 注意：这里没有任何 Platform Channel 调用，完全是纯 Dart 计算
  static Future<String> _heavyJsonSerializeTask(_ExportPayload payload) async {
    try {
      // 1. 内存 Map 提速组装 (O(1) 查询聚合)
      final highlightsMap = <String, List<Map<String, dynamic>>>{};
      for (final h in payload.highlights) {
        final bookId = h['book_id'] as String;
        highlightsMap.putIfAbsent(bookId, () => []).add(h);
      }

      final bookmarksMap = <String, List<Map<String, dynamic>>>{};
      for (final b in payload.bookmarks) {
        final bookId = b['book_id'] as String;
        bookmarksMap.putIfAbsent(bookId, () => []).add(b);
      }

      // 2. 构建嵌套树
      final assembledBooksList = payload.books.map((book) {
        final bookId = book['id'] as String;
        final mutableBook = Map<String, dynamic>.from(book);
        mutableBook['highlights'] = highlightsMap[bookId] ?? [];
        mutableBook['bookmarks'] = bookmarksMap[bookId] ?? [];
        // Only covers the user chose: the others come out of the book again.
        // ponytail: base64 inside the JSON, ~100 KB a cover; a ZIP if people
        // set covers by the thousand.
        final cover = payload.coverPaths[bookId];
        if (cover != null && File(cover).existsSync()) {
          mutableBook['cover_image'] =
              base64Encode(File(cover).readAsBytesSync());
        }
        final encoding = payload.txtEncodings[bookId];
        if (encoding != null) mutableBook['txt_encoding'] = encoding;
        return mutableBook;
      }).toList();

      final exportMap = {
        // 2 only adds fields; older versions of the app ignore them.
        'version': 2,
        'export_date': DateTime.now().toIso8601String(),
        'app_name': 'Nyan Read',
        'settings': payload.settings,
        'books': assembledBooksList,
      };

      // 3. 绞肉机：极其沉重的 JSON 序列化 (现在完全与 UI 线程隔离)
      final jsonString = jsonEncode(exportMap);

      // 4. I/O 写入临时沙盒目录
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final tempFile =
          File(join(
              payload.tempDirPath, '$exportFilePrefix$timestamp.json'));
      await tempFile.writeAsString(jsonString, flush: true);

      debugPrint(
          '--- [Isolate Serialize] 完成! 尺寸: ${(tempFile.lengthSync() / 1024).toStringAsFixed(2)} KB ---');
      return tempFile.path;
    } catch (e, stack) {
      debugPrint('--- [Isolate Serialize Error] $e\n$stack ---');
      throw Exception('Data export failed: $e');
    }
  }

  /// 机制 E: 全局资产导入恢复 (Data Restore)
  /// file_picker 选文件 → Isolate 负责 readAsString + jsonDecode
  ///
  /// Returns null when the user cancelled the picker.
  Future<Map<String, dynamic>?> pickBackup() async {
    // 1. 在主线程唤起文件选择器（Platform Channel）
    final pick = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      allowMultiple: false,
    );

    if (pick == null || pick.files.single.path == null) {
      return null; // 用户取消，无需报错
    }

    final filePath = pick.files.single.path!;

    // 2. 将 readAsString + jsonDecode 推入 Isolate 防 OOM 与掉帧
    return Isolate.run(() => _heavyJsonParseTask(filePath));
  }

  /// Restores [backup] into the books this device already has.
  Future<RestoreResult> restoreBackup(Map<String, dynamic> backup) async {
    final result = await _dbService.restoreDataBatch(backup);
    await _restoreCoversAndEncodings(backup);
    final settings = backup['settings'];
    if (settings is Map<String, dynamic>) {
      await _readerPreferences.importSettings(settings);
    }
    return result;
  }

  /// The books of [backup] that are not on this device, by content signature.
  /// A book without a signature cannot be recognised, so it is not in here;
  /// nor is one that a local book still without a signature may well be (the
  /// restore matches those by title), or it would be added twice.
  Future<Map<String, Map<String, dynamic>>> missingBooks(
      Map<String, dynamic> backup) async {
    final rows = await _dbService.getAllBooks();
    final local = {for (final row in rows) row['content_signature']};
    final unsignedTitles = {
      for (final row in rows)
        if ((row['content_signature'] as String? ?? '').isEmpty) row['title'],
    };
    return {
      for (final book in _booksOf(backup))
        if (book['content_signature'] case final String signature
            when signature.isNotEmpty &&
                !local.contains(signature) &&
                !unsignedTitles.contains(book['title']))
          signature: book,
    };
  }

  /// Looks through [documents] (as listed by
  /// [BookSourcePlatform.listTreeDocuments]) for the missing books of [backup],
  /// puts those it finds on their shelf and restores them.
  ///
  /// Matches by content only, never by name. Nothing is written until the
  /// search is over; cancelling it keeps what was found. Running it again is
  /// safe: a book that is already here is not missing. Returns [previous] with
  /// the new books counted in.
  Future<RestoreResult> restoreFromFolder(
    Map<String, dynamic> backup, {
    required RestoreResult previous,
    required List<Map<Object?, Object?>> documents,
    required bool Function() isCancelled,
    required void Function(int current) onProgress,
    @visibleForTesting
    Future<String?> Function(String uri, String name) signatureOf =
        _signatureOf,
  }) async {
    final wanted = await missingBooks(backup);
    final found = <String, Book>{};
    for (final (i, document) in documents.indexed) {
      if (isCancelled() || found.length == wanted.length) break;
      onProgress(i + 1);
      final uri = document['uri'];
      final name = document['name'];
      if (uri is! String || name is! String) continue;
      final signature = await signatureOf(uri, name);
      final book = wanted[signature];
      if (signature == null || book == null || found.containsKey(signature)) {
        continue;
      }
      found[signature] = _bookFrom(book, signature, uri, name);
    }
    if (found.isEmpty) return previous;

    await _dbService.insertBooks([for (final b in found.values) b.toMap()]);
    final entries = [
      for (final book in _booksOf(backup))
        if (found.containsKey(book['content_signature'])) book,
    ];
    await restoreBackup({'books': entries});
    return RestoreResult(
      matched: previous.matched + entries.length,
      written: previous.written + found.length,
      unmatched: previous.unmatched - entries.length,
      movedToPrivate: previous.movedToPrivate +
          found.values.where((b) => b.isPrivate).length,
    );
  }

  static Future<String?> _signatureOf(String uri, String name) =>
      BookImportFingerprint.computeForSource(
        sourceType: BookSourceType.androidTreeUri,
        sourceLocator: uri,
        locatorHint: name,
      );

  /// The row for a book found again. Private from the start, so it never shows
  /// on the public shelf; progress is left to the restore that follows.
  static Book _bookFrom(Map<String, dynamic> backup, String signature,
      String uri, String fileName) {
    final title = backup['title'];
    final author = backup['author'];
    final addedAt = backup['added_at'];
    final name = title is String && title.isNotEmpty
        ? title
        : basenameWithoutExtension(fileName);
    return Book(
      id: const Uuid().v4(),
      title: name,
      titleSortKey: buildTitleSortKey(name),
      author: author is String ? author : 'Unknown',
      sourceLocator: uri,
      sourceType: BookSourceType.androidTreeUri,
      format: extension(fileName).replaceAll('.', '').toLowerCase(),
      isPrivate: backup['is_private'] == 1,
      addedAt:
          addedAt is int ? addedAt : DateTime.now().millisecondsSinceEpoch,
      contentSignature: signature,
    );
  }

  /// Fills in what the database rows do not carry, where the book has none.
  Future<void> _restoreCoversAndEncodings(Map<String, dynamic> backup) async {
    final local = {
      for (final row in await _dbService.getAllBooks())
        row['content_signature']: row,
    };
    for (final book in _booksOf(backup)) {
      final signature = book['content_signature'];
      final row = signature is String && signature.isNotEmpty
          ? local[signature]
          : null;
      if (row == null) continue;
      final id = row['id'] as String;

      final encoding = TxtEncoding.values.asNameMap()[book['txt_encoding']];
      if (encoding != null &&
          _readerPreferences.txtEncodingFor(id) == TxtEncoding.auto) {
        await _readerPreferences.setTxtEncoding(id, encoding);
      }

      final cover = book['cover_image'];
      if (cover is! String || row['cover_path'] != null) continue;
      try {
        final name = await BookCoverStore.saveBytes(id, base64Decode(cover));
        await _dbService.updateBook(id, {'cover_path': name});
      } catch (e) {
        // The book shows its own cover, or none.
        debugPrint('Restoring a cover failed: ${e.runtimeType}');
      }
    }
  }

  static Iterable<Map<String, dynamic>> _booksOf(Map<String, dynamic> backup) {
    final books = backup['books'];
    return books is List ? books.whereType<Map<String, dynamic>>() : const [];
  }

  /// [Isolate 内部] 单纯做文件读取和 JSON 解析，无任何 Platform Channel 调用
  static Map<String, dynamic> _heavyJsonParseTask(String filePath) {
    final content = File(filePath).readAsStringSync();
    return jsonDecode(content) as Map<String, dynamic>;
  }
}

class _ExportPayload {
  final String tempDirPath;
  final List<Map<String, dynamic>> books;
  final List<Map<String, dynamic>> highlights;
  final List<Map<String, dynamic>> bookmarks;

  /// By book id: the file of a chosen cover, and a TXT encoding set by hand.
  final Map<String, String> coverPaths;
  final Map<String, String> txtEncodings;
  final Map<String, Object> settings;

  _ExportPayload({
    required this.tempDirPath,
    required this.books,
    required this.highlights,
    required this.bookmarks,
    required this.coverPaths,
    required this.txtEncodings,
    required this.settings,
  });
}
