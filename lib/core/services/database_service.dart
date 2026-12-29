import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/book.dart';
import '../utils/title_sort_key.dart';

/// Outcome of a `quick_check` run. [unknown] means the check could not be
/// completed for a reason that says nothing about the file (disk full,
/// locked, permissions) and must never be treated as corruption.
enum QuickCheckVerdict { healthy, corrupt, unknown }

class DatabaseService {
  Database? _database;

  DatabaseService();

  /// Wraps an already-open database so tests can skip path_provider.
  @visibleForTesting
  DatabaseService.withDatabase(Database db) : _database = db;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'nyan_read.db');

    // Self-heal the database before opening it.
    await checkAndHealDatabase(path);

    final db = await openDatabase(
      path,
      version: 10,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    await _ensureHighlightColumns(db);
    await _ensureBookColumns(db);
    await _ensureHotIndexes(db);
    final appDocsDir = await getApplicationDocumentsDirectory();
    await _backfillBookStorageTypes(db, appDocsDir.path);
    return db;
  }

  // Hot-path indexes defended outside of version migration as well, so older
  // corrupted installs that somehow landed at v>=9 without the indexes still
  // get them. Creating an existing index with IF NOT EXISTS is a cheap no-op.
  Future<void> _ensureHotIndexes(Database db) async {
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_highlights_book ON highlights(book_id, paragraph_index, start_offset)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_bookmarks_book ON bookmarks(book_id, page_index)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_books_privacy_last_read ON books(is_private, last_read_at)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_books_privacy_added_at ON books(is_private, added_at)');
  }

  Future<void> _ensureHighlightColumns(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(highlights)');
    final columnNames =
        columns.map((row) => row['name']).whereType<String>().toSet();

    if (!columnNames.contains('pre_context')) {
      await db.execute(
          'ALTER TABLE highlights ADD COLUMN pre_context TEXT DEFAULT ""');
    }
    if (!columnNames.contains('post_context')) {
      await db.execute(
          'ALTER TABLE highlights ADD COLUMN post_context TEXT DEFAULT ""');
    }
    if (!columnNames.contains('is_healed')) {
      await db.execute(
          'ALTER TABLE highlights ADD COLUMN is_healed INTEGER DEFAULT 0');
    }
  }

  Future<void> _ensureBookColumns(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(books)');
    final columnNames =
        columns.map((row) => row['name']).whereType<String>().toSet();

    if (!columnNames.contains('content_signature')) {
      await db.execute('ALTER TABLE books ADD COLUMN content_signature TEXT');
    }
    if (!columnNames.contains('storage_type')) {
      await db.execute(
          "ALTER TABLE books ADD COLUMN storage_type TEXT DEFAULT 'external_path'");
    }
    if (!columnNames.contains('source_type')) {
      await db.execute(
          "ALTER TABLE books ADD COLUMN source_type TEXT DEFAULT 'file_path'");
    }
    if (!columnNames.contains('title_sort_key')) {
      await db.execute('ALTER TABLE books ADD COLUMN title_sort_key TEXT');
    }
    if (!columnNames.contains('finished_at')) {
      await db.execute('ALTER TABLE books ADD COLUMN finished_at INTEGER');
    }
    if (!columnNames.contains('tags')) {
      await db.execute('ALTER TABLE books ADD COLUMN tags TEXT');
    }
    await _backfillMissingAddedAt(db);
    await _backfillMissingTitleSortKeys(db);
  }

  Future<void> _backfillMissingAddedAt(Database db) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.rawUpdate(
      'UPDATE books SET added_at = ? WHERE added_at IS NULL',
      [now],
    );
  }

  Future<void> _backfillMissingTitleSortKeys(Database db) async {
    final rows = await db.query(
      'books',
      columns: ['id', 'title'],
      where: 'title_sort_key IS NULL OR title_sort_key = ?',
      whereArgs: [''],
    );
    if (rows.isEmpty) return;

    final batch = db.batch();
    for (final row in rows) {
      final id = row['id'] as String?;
      final title = row['title'] as String?;
      if (id == null || title == null) {
        continue;
      }
      batch.update(
        'books',
        {'title_sort_key': buildTitleSortKey(title)},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> _backfillBookStorageTypes(
      Database db, String appDocsPath) async {
    final rows = await db.query(
      'books',
      columns: ['id', 'file_path', 'storage_type', 'source_type'],
      where: 'storage_type IS NULL OR storage_type = ?',
      whereArgs: [''],
    );
    if (rows.isEmpty) return;

    final normalizedAppDocsPath = normalize(appDocsPath).toLowerCase();
    final batch = db.batch();

    for (final row in rows) {
      final id = row['id'] as String?;
      final filePath = row['file_path'] as String?;
      final sourceType = row['source_type'] as String?;
      if (sourceType != null && sourceType != 'file_path') {
        continue;
      }
      if (id == null || id.isEmpty || filePath == null || filePath.isEmpty) {
        continue;
      }

      final normalizedFilePath = normalize(filePath).toLowerCase();
      final storageType = isWithin(normalizedAppDocsPath, normalizedFilePath)
          ? 'app_private_copy'
          : 'external_path';

      batch.update(
        'books',
        {'storage_type': storageType},
        where: 'id = ?',
        whereArgs: [id],
      );
    }

    await batch.commit(noResult: true);
  }

  // -------------------------------------------------------------------------
  // Backup helpers — called by BackupRecoveryService
  // -------------------------------------------------------------------------

  /// Returns `true` when the main SQLite file already exists on disk.
  /// Used by BackupRecoveryService to skip backup before any book has been
  /// opened (the lazy DB initialiser would otherwise create an empty file just
  /// to back it up, wasting I/O on pause).
  Future<bool> isDatabaseFilePresent() async {
    final dbPath = await getDatabasesPath();
    return File(join(dbPath, 'nyan_read.db')).existsSync();
  }

  /// Creates a self-consistent checkpoint copy of the main database at
  /// [destPath] using SQLite's built-in `VACUUM INTO` command (3.27+).
  ///
  /// Unlike raw triad copies (`.db` + `.db-wal` + `.db-shm`), the output
  /// file is fully checkpointed — all WAL pages are incorporated — so it
  /// can be restored without sidecar files.  Safe to call while the database
  /// is open and being written to: SQLite holds a shared read lock for the
  /// duration and serializes concurrent writers.
  Future<void> backupViaVacuumInto(String destPath) async {
    final db = await database;
    // Forward slashes are accepted on all platforms by SQLite; this avoids
    // backslash-in-string-literal edge cases on Windows dev builds.
    final safePath = destPath.replaceAll('\\', '/').replaceAll("'", "''");
    await db.execute("VACUUM INTO '$safePath'");
  }

  /// Classifies a `PRAGMA quick_check` result row. Anything but "ok" is
  /// definite corruption.
  @visibleForTesting
  static QuickCheckVerdict classifyQuickCheckStatus(String status) =>
      status.toLowerCase() == 'ok'
          ? QuickCheckVerdict.healthy
          : QuickCheckVerdict.corrupt;

  /// Classifies an exception thrown while opening / checking the database.
  /// Only SQLite's explicit corruption messages count as corrupt; disk
  /// full, locked file, permission errors etc. are transient environment
  /// faults and stay unknown. Deliberately a short keyword list: missing a
  /// corruption (one fewer restore) is cheap, a false positive quarantines a
  /// healthy library.
  @visibleForTesting
  static QuickCheckVerdict classifyCheckError(Object error) {
    final message = error.toString().toLowerCase();
    const corruptMarkers = ['malformed', 'not a database', 'corrupt'];
    return corruptMarkers.any(message.contains)
        ? QuickCheckVerdict.corrupt
        : QuickCheckVerdict.unknown;
  }

  /// Self-heal entry point. Only a *definite* corruption verdict triggers a
  /// restore; an inconclusive check is retried once and then left alone so
  /// the real error surfaces on open instead of the library being replaced
  /// (and, historically, silently emptied). [check] / [restore] / [retryDelay]
  /// are test seams; [restore] receives the pre-heal copy path (or null).
  @visibleForTesting
  Future<void> checkAndHealDatabase(
    String mainDbPath, {
    Future<QuickCheckVerdict> Function(String path)? check,
    Future<void> Function(String mainDbPath, String? preservedCopyPath)?
        restore,
    Duration retryDelay = const Duration(milliseconds: 500),
  }) async {
    if (!File(mainDbPath).existsSync()) return;
    final runCheck = check ?? _quickCheck;
    final runRestore = restore ?? _restoreFromLatestBackup;

    // Android's default SQLite error handler deletes a database file the
    // moment it hits SQLITE_CORRUPT (and header-damaged files too), i.e.
    // *inside* the check below and before the worker could archive it. Keep
    // a plain copy first; if the check then reports corruption it becomes the
    // permanent salvage copy. Copy failure (e.g. disk full) must never block
    // startup: log and go on without the safety net.
    final snapshot = await Isolate.run(() => snapshotMainForHeal(mainDbPath));
    for (final line in snapshot.logs) {
      debugPrint(line);
    }
    final preservedCopy = snapshot.ok ? preservedCopyPathFor(mainDbPath) : null;

    // sqflite's Platform Channel MUST run on the main isolate, so the
    // integrity check stays here. Phase 2 · P0-7 moves the *recovery*
    // work (rename / copy / delete of the WAL + SHM triad) into an
    // isolate so a corrupt-DB boot no longer holds the splash screen on
    // Android while we shuffle megabytes of backup files.
    //
    // We also deliberately avoid `openReadOnlyDatabase` because it skips
    // the WAL, which would hide some classes of corruption.
    //
    // quick_check (not integrity_check): the full check is O(db size) and
    // runs on every cold start *before* getIt.allReady(), so a large
    // library on a slow device could blow the DI bootstrap timeout.
    // quick_check skips the slow index-content verification but still
    // catches page-level corruption — the class that actually crashes
    // sqflite at runtime.
    var verdict = await runCheck(mainDbPath);
    if (verdict == QuickCheckVerdict.unknown) {
      debugPrint(
          '--- [DatabaseService] quick_check inconclusive; retrying once ---');
      await Future<void>.delayed(retryDelay);
      verdict = await runCheck(mainDbPath);
    }

    switch (verdict) {
      case QuickCheckVerdict.healthy:
        debugPrint(
            '--- [DatabaseService] Main database quick_check passed (ok) ---');
      case QuickCheckVerdict.corrupt:
        debugPrint('--- [DatabaseService] Database self-heal triggered ---');
        // The restore owns (and cleans up) the copy from here on.
        await runRestore(mainDbPath, preservedCopy);
        return;
      case QuickCheckVerdict.unknown:
        debugPrint(
            '--- [DatabaseService] quick_check still inconclusive; leaving database untouched ---');
    }
    if (preservedCopy != null) await _discardPreservedCopy(mainDbPath);
  }

  static const _preservedCopySuffix = '.preheal';

  /// Where the pre-heal copy of [mainDbPath] lives; its sidecars are
  /// `<path>-wal` / `<path>-shm`, the same naming archives use.
  @visibleForTesting
  static String preservedCopyPathFor(String mainDbPath) =>
      '$mainDbPath$_preservedCopySuffix';

  /// Copies the main DB (and `-wal`/`-shm` when present) to the fixed
  /// pre-heal names, overwriting leftovers from a crashed earlier boot.
  /// All-or-nothing: on any failure everything copied is removed again, so a
  /// half-set (e.g. a fresh DB with an older WAL) can never be rolled back.
  /// Isolate-safe; only strings cross the boundary.
  @visibleForTesting
  static ({bool ok, List<String> logs}) snapshotMainForHeal(
      String mainDbPath) {
    final logs = <String>[];
    final target = preservedCopyPathFor(mainDbPath);
    try {
      File(mainDbPath).copySync(target);
      for (final suffix in _sidecarSuffixes) {
        final source = File('$mainDbPath$suffix');
        if (source.existsSync()) {
          source.copySync('$target$suffix');
        } else {
          // Stale sidecar from a previous boot must not pair with this copy.
          final stale = File('$target$suffix');
          if (stale.existsSync()) stale.deleteSync();
        }
      }
      return (ok: true, logs: logs);
    } catch (e) {
      logs.add(
          '--- [DatabaseService] Pre-heal copy failed ($e); continuing without a safety copy ---');
      _deleteAllPreserved(mainDbPath, logs);
      return (ok: false, logs: logs);
    }
  }

  static void _deleteAllPreserved(String mainDbPath, List<String> logs) {
    final target = preservedCopyPathFor(mainDbPath);
    _deleteIgnoringErrors(File(target), logs);
    for (final suffix in _sidecarSuffixes) {
      _deleteIgnoringErrors(File('$target$suffix'), logs);
    }
  }

  Future<void> _discardPreservedCopy(String mainDbPath) async {
    final logs = await Isolate.run(() {
      final logs = <String>[];
      _deleteAllPreserved(mainDbPath, logs);
      return logs;
    });
    for (final line in logs) {
      debugPrint(line);
    }
  }

  /// Turns the pre-heal copy into a permanent salvage copy
  /// `<main>_corrupted_<ms>.bak` (+ `-wal`/`-shm`), the same naming the
  /// restore worker uses when it archives the original itself.
  @visibleForTesting
  static List<String> promotePreservedCopy(String mainDbPath) {
    final logs = <String>[];
    final source = preservedCopyPathFor(mainDbPath);
    final target =
        '${mainDbPath}_corrupted_${DateTime.now().millisecondsSinceEpoch}.bak';
    for (final suffix in ['', ..._sidecarSuffixes]) {
      final file = File('$source$suffix');
      if (file.existsSync()) _archiveOrDelete(file, '$target$suffix', logs);
    }
    return logs;
  }

  /// How many `_corrupted_*.bak` salvage sets (db + sidecars) to keep.
  static const int _maxSalvageCopies = 2;

  /// Deletes all but the newest [keep] `<main>_corrupted_<ms>.bak` sets next
  /// to [mainDbPath] (with their `-wal`/`-shm`). Failures only produce log
  /// lines. Isolate-safe.
  @visibleForTesting
  static List<String> pruneSalvageCopies(String mainDbPath,
      {int keep = _maxSalvageCopies}) {
    final logs = <String>[];
    try {
      final prefix = '${basename(mainDbPath)}_corrupted_';
      final found = <({File file, int stamp})>[];
      for (final entry in Directory(dirname(mainDbPath)).listSync()) {
        if (entry is! File) continue;
        final name = basename(entry.path);
        if (!name.startsWith(prefix) || !name.endsWith('.bak')) continue;
        final stamp =
            int.tryParse(name.substring(prefix.length, name.length - 4));
        if (stamp != null) found.add((file: entry, stamp: stamp));
      }
      found.sort((a, b) => b.stamp.compareTo(a.stamp));
      for (final old in found.skip(keep)) {
        _deleteIgnoringErrors(old.file, logs);
        for (final suffix in _sidecarSuffixes) {
          _deleteIgnoringErrors(File('${old.file.path}$suffix'), logs);
        }
      }
    } catch (e) {
      logs.add('--- [DatabaseService] Salvage copy cleanup failed: $e ---');
    }
    return logs;
  }

  /// Opens [path] and runs `PRAGMA quick_check`. Never throws: failures are
  /// classified via [classifyCheckError]. sqflite's Platform Channel MUST run
  /// on the main isolate, which is why restored candidates are verified here
  /// and not inside the restore worker.
  Future<QuickCheckVerdict> _quickCheck(String path) async {
    try {
      final db = await openDatabase(path, singleInstance: false);
      try {
        final result = await db.rawQuery('PRAGMA quick_check;');
        final status = result.first.values.first as String;
        final verdict = classifyQuickCheckStatus(status);
        if (verdict != QuickCheckVerdict.healthy) {
          debugPrint(
              '--- [DatabaseService] quick_check failed: PRAGMA quick_check = $status ---');
        }
        return verdict;
      } finally {
        await db.close();
      }
    } catch (e) {
      final verdict = classifyCheckError(e);
      debugPrint(
          '--- [DatabaseService] quick_check could not run (${verdict.name}): $e ---');
      return verdict;
    }
  }

  Future<void> _restoreFromLatestBackup(
      String mainDbPath, String? preservedCopyPath) async {
    try {
      final dbPath = await getDatabasesPath();
      final backupDirPath = join(dbPath, 'backups');
      await restoreFromBackupDir(
          mainDbPath: mainDbPath,
          backupDirPath: backupDirPath,
          preservedCopyPath: preservedCopyPath);
    } catch (e, stack) {
      debugPrint(
          '--- [DatabaseService] Catastrophic recovery failed - $e\n$stack ---');
    }
  }

  /// Upper bound on restore rounds. Each failed round quarantines (renames)
  /// its candidate so the set strictly shrinks; the cap only matters if a
  /// rename silently misbehaves. Backups keep at most 3 snapshots plus any
  /// legacy triad dirs, so this is generous.
  static const int _maxRestoreAttempts = 8;

  /// Restore-with-verification loop, split from [_restoreFromLatestBackup]
  /// only so tests can drive it against a temp directory.
  ///
  /// A `VACUUM INTO` snapshot runs in the AppLifecycleState.paused window,
  /// where Android routinely kills the process — that leaves a *non-empty
  /// but truncated* .db file which the old "size > 0" check happily
  /// restored, and, being newest by mtime, kept restoring on every boot
  /// (worst case: a startup-failure loop). Now every restored candidate
  /// must pass `PRAGMA quick_check` on the main isolate; failures are
  /// quarantined by rename so the next round picks the next-newest snapshot.
  ///
  /// The original is never deleted. If the worker archives it, the
  /// `_corrupted_<ms>.bak*` files are the salvage copy. If the main file was
  /// already gone on entry (Android's corruption handler deletes it during
  /// the check), the pre-heal copy ([preservedCopyPath], see
  /// [checkAndHealDatabase]) is promoted to that same name instead. Only the
  /// newest [_maxSalvageCopies] sets are kept.
  ///
  /// When every snapshot fails: if the main file was present on entry the
  /// original is copied back (the salvage copy stays); if the OS had already
  /// deleted it, it is NOT resurrected — SQLite has judged it corrupt and the
  /// OS would just delete it again on first use, so the app starts on a
  /// fresh DB with the salvage copy left in the databases directory.
  @visibleForTesting
  Future<void> restoreFromBackupDir({
    required String mainDbPath,
    required String backupDirPath,
    String? preservedCopyPath,
  }) async {
    final originalPresent = File(mainDbPath).existsSync();
    if (preservedCopyPath != null) {
      // Done before any restore work so the salvage copy is permanent even
      // if the process dies mid-restore. With the main file still present
      // the worker archives it itself, so the pre-heal copy is redundant.
      final logs = await Isolate.run(() {
        if (!originalPresent) return promotePreservedCopy(mainDbPath);
        final logs = <String>[];
        _deleteAllPreserved(mainDbPath, logs);
        return logs;
      });
      for (final line in logs) {
        debugPrint(line);
      }
    }
    var settled = false;
    // Where the isolate archived the original main DB in round 1. Later
    // rounds start from a deleted main file and never archive again, so
    // only the first non-null value is the user's original library.
    String? originalArchive;
    for (var attempt = 0; attempt < _maxRestoreAttempts; attempt++) {
      // Phase 2 / P0-7: the restore itself is pure file-system work (no
      // sqflite channel calls), so we hand it to a helper isolate to keep
      // the boot path off the UI thread. Only primitive strings cross the
      // isolate boundary. Logs are collected and replayed on the main
      // isolate via debugPrint so they still show up in IDE consoles.
      final outcome = await Isolate.run(
        () => runRestoreFromBackup(
          mainDbPath: mainDbPath,
          backupDirPath: backupDirPath,
        ),
      );

      for (final line in outcome.logs) {
        debugPrint(line);
      }
      originalArchive ??= outcome.archivedPath;

      final restoredFrom = outcome.restoredFromPath;
      if (restoredFrom == null) {
        // No candidate could be restored (none found, or all exhausted).
        break;
      }

      final verdict = await _quickCheck(mainDbPath);
      if (verdict == QuickCheckVerdict.healthy) {
        debugPrint('--- [DatabaseService] Restored DB passed quick_check ---');
        settled = true;
        break;
      }
      if (verdict == QuickCheckVerdict.unknown) {
        // Can't tell (disk full / locked ...): don't quarantine a snapshot
        // that may be fine. Keep the restored file; a real problem surfaces
        // as a normal open error instead of another round of file shuffling.
        debugPrint(
            '--- [DatabaseService] Restored DB check inconclusive; keeping it ---');
        settled = true;
        break;
      }

      // Quarantine by rename, not delete: the snapshot may still be
      // manually salvageable, and losing the `.db` suffix (flat format) or
      // the `nyan_read.db` name (legacy dirs) removes it from candidate
      // discovery, so the next round cannot pick it again.
      final quarantinePath =
          '$restoredFrom.quarantined_${DateTime.now().millisecondsSinceEpoch}';
      debugPrint(
          '--- [DatabaseService] Restored DB failed quick_check; quarantining snapshot ---');
      try {
        File(restoredFrom).renameSync(quarantinePath);
      } catch (e) {
        debugPrint(
            '--- [DatabaseService] Quarantine rename failed ($e); aborting retries to avoid a restore loop ---');
        break;
      }
      // Drop the bad restored main file so the next round starts clean and
      // the worker does not archive it as a "corrupted original".
      try {
        File(mainDbPath).deleteSync();
      } catch (e) {
        debugPrint(
            '--- [DatabaseService] Warning: could not delete failed restore: $e ---');
      }
    }

    if (!settled) {
      // Every give-up exit (no usable snapshot, quarantine failure, attempt
      // cap) lands here.
      final archive = originalArchive;
      if (originalPresent && archive != null) {
        // A possibly damaged library still opens (or fails loudly), whereas
        // a missing file makes openDatabase silently create an empty one.
        debugPrint(
            '--- [DatabaseService] Restore gave up; copying the original database back ---');
        final logs = await Isolate.run(() => restoreOriginalFromArchive(
            mainDbPath: mainDbPath, archivedPath: archive));
        for (final line in logs) {
          debugPrint(line);
        }
      } else if (!originalPresent) {
        // OS already deleted the corrupt original: start fresh, salvage copy
        // stays. Drop a failed restore's leftovers so they are not opened.
        debugPrint(
            '--- [DatabaseService] Restore gave up; original was already removed, starting fresh (salvage copy kept) ---');
        final logs = await Isolate.run(() {
          final logs = <String>[];
          for (final path in [
            mainDbPath,
            '$mainDbPath-wal',
            '$mainDbPath-shm'
          ]) {
            _deleteIgnoringErrors(File(path), logs);
          }
          return logs;
        });
        for (final line in logs) {
          debugPrint(line);
        }
      }
      // else: archiving failed and the worker left the original untouched.
    }

    final pruneLogs =
        await Isolate.run(() => pruneSalvageCopies(mainDbPath));
    for (final line in pruneLogs) {
      debugPrint(line);
    }
  }

  /// Copies the archived original ([archivedPath]) back to [mainDbPath],
  /// discarding whatever failed-restore leftovers sit there (main file and
  /// its sidecars), then copies the original's archived `-wal`/`-shm` back
  /// so commits that were never checkpointed are not lost. Always a copy:
  /// the archive stays as the salvage copy, because SQLite may judge the
  /// original corrupt again and the OS delete it. Isolate-safe; returns log
  /// lines.
  @visibleForTesting
  static List<String> restoreOriginalFromArchive({
    required String mainDbPath,
    required String archivedPath,
  }) {
    final logs = <String>[];
    try {
      final archive = File(archivedPath);
      if (!archive.existsSync()) {
        logs.add(
            '--- [DatabaseService] Rollback skipped: archived original is missing ---');
        return logs;
      }
      for (final path in [mainDbPath, '$mainDbPath-wal', '$mainDbPath-shm']) {
        _deleteIgnoringErrors(File(path), logs);
      }
      archive.copySync(mainDbPath);
      for (final suffix in _sidecarSuffixes) {
        final sidecar = File('$archivedPath$suffix');
        if (!sidecar.existsSync()) continue;
        try {
          sidecar.copySync('$mainDbPath$suffix');
        } catch (e) {
          logs.add(
              '--- [DatabaseService] Warning: could not put back $suffix sidecar: $e ---');
        }
      }
      logs.add('--- [DatabaseService] Original database copied back ---');
    } catch (e) {
      logs.add(
          '--- [DatabaseService] Rollback of original database failed: $e ---');
    }
    return logs;
  }

  static const _sidecarSuffixes = ['-wal', '-shm'];

  /// Isolate worker for [_restoreFromLatestBackup]. Discovers the best
  /// available backup snapshot and copies it over the corrupted main DB.
  ///
  /// Understands two snapshot formats so it can restore from either:
  ///   • New format (VACUUM INTO): a flat `.db` file directly inside the
  ///     `backups/` directory (e.g. `backups/nyan_read_<ms>.db`).
  ///   • Legacy format (raw triad copy): a subdirectory named
  ///     `snapshot_<timestamp>/` that contains `nyan_read.db`.
  ///
  /// Always picks the newest snapshot by `modified` timestamp, regardless
  /// of format.  The corrupted main file is archived as
  /// `<path>_corrupted_<ms>.bak` and its `-wal`/`-shm` sidecars as
  /// `<archive>-wal` / `<archive>-shm`, so SQLite opens the restored DB
  /// cleanly while a rollback can still bring the original back whole.
  ///
  /// If the main file cannot be archived the worker gives up WITHOUT
  /// touching it: writing over or deleting an unarchived original is the one
  /// way this routine could leave the user with nothing.
  ///
  /// [archive] is a test seam to simulate archive failure.
  @visibleForTesting
  static DbRestoreOutcome runRestoreFromBackup({
    required String mainDbPath,
    required String backupDirPath,
    bool Function(File file, String archivePath, List<String> logs)? archive,
  }) {
    final archiveMain = archive ?? _archiveOrDelete;
    final logs = <String>[];
    // Declared outside the try so the catch-all can still report where the
    // original went — the caller needs it to roll back.
    String? archivedPath;
    try {
      final backupDir = Directory(backupDirPath);
      if (!backupDir.existsSync()) {
        logs.add(
            '--- [DatabaseService] Self-heal aborted: no backup directory available ---');
        return DbRestoreOutcome(logs);
      }

      // Collect candidates from both snapshot formats.
      final candidates = <_BackupCandidate>[];
      for (final entry in backupDir.listSync()) {
        // New format: flat .db file produced by VACUUM INTO.
        if (entry is File && entry.path.endsWith('.db')) {
          candidates.add(_BackupCandidate(
            file: entry,
            modified: entry.statSync().modified,
          ));
        }
        // Legacy format: subdirectory containing nyan_read.db (raw triad copy).
        // Use the inner file's mtime rather than the directory mtime so that
        // the comparison is consistent with the flat-file strategy and the
        // timestamp can be controlled in tests via File.setLastModifiedSync.
        if (entry is Directory) {
          final legacyDb = File(join(entry.path, 'nyan_read.db'));
          if (legacyDb.existsSync()) {
            candidates.add(_BackupCandidate(
              file: legacyDb,
              modified: legacyDb.statSync().modified,
            ));
          }
        }
      }

      if (candidates.isEmpty) {
        logs.add(
            '--- [DatabaseService] Self-heal aborted: no backup snapshots found ---');
        return DbRestoreOutcome(logs);
      }

      // Newest snapshot wins regardless of format.
      candidates.sort((a, b) => b.modified.compareTo(a.modified));

      // Archive the corrupted main file before overwriting it.
      // Use rename → copy+delete fallback chain because renameSync can fail
      // on Windows (cross-drive, locked file) and on mobile
      // (cross-filesystem).  If neither works we abort: the original stays
      // exactly where it is, and the candidate-failure cleanup below (which
      // deletes the main path) must never run against an unarchived original.
      final corruptFile = File(mainDbPath);
      final ts = DateTime.now().millisecondsSinceEpoch;
      if (corruptFile.existsSync()) {
        final target = '${mainDbPath}_corrupted_$ts.bak';
        if (!archiveMain(corruptFile, target, logs)) {
          logs.add(
              '--- [DatabaseService] Could not archive the original database; leaving it untouched and skipping restore ---');
          return DbRestoreOutcome(logs);
        }
        archivedPath = target;

        // Archive -wal/-shm next to the archive (best-effort) so un-
        // checkpointed commits survive a rollback. They MUST leave the main
        // path either way: a stale WAL applied on top of the restored file
        // could re-corrupt it, so fall back to deleting.
        for (final suffix in _sidecarSuffixes) {
          final sidecar = File('$mainDbPath$suffix');
          if (!sidecar.existsSync()) continue;
          if (!_archiveOrDelete(sidecar, '$target$suffix', logs)) {
            _deleteIgnoringErrors(sidecar, logs);
          }
        }
      }

      // Main is absent or archived by now. Sweep any sidecars that had no
      // main file (or that archiving left behind) so none gets applied to
      // the restored DB.
      for (final suffix in _sidecarSuffixes) {
        _deleteIgnoringErrors(File('$mainDbPath$suffix'), logs);
      }

      // Try backup candidates in newest-first order.  If a candidate's file
      // is empty or unreadable (indicates a bad backup), move on to the next
      // so a single corrupt snapshot doesn't block recovery entirely.
      // Deeper corruption (truncated but non-empty snapshots) cannot be
      // detected here — sqflite is main-isolate-only — so the caller
      // quick_checks the result via [restoredFromPath] and quarantines it.
      for (final candidate in candidates) {
        logs.add(
            '--- [DatabaseService] Attempting restore from: ${candidate.file.path} ---');
        try {
          candidate.file.copySync(mainDbPath);
          final restoredSize = File(mainDbPath).lengthSync();
          if (restoredSize == 0) {
            // Zero-byte file indicates the backup itself is unusable.
            throw Exception('Restored file is empty (${candidate.file.path})');
          }
          logs.add(
              '--- [DatabaseService] Restore succeeded ($restoredSize bytes) ---');
          return DbRestoreOutcome(logs,
              restoredFromPath: candidate.file.path,
              archivedPath: archivedPath);
        } catch (e) {
          logs.add(
              '--- [DatabaseService] Copy failed from ${candidate.file.path}: $e; trying next candidate ---');
          // Remove any partial write so the next attempt starts clean.
          _deleteIgnoringErrors(File(mainDbPath), logs);
        }
      }

      logs.add(
          '--- [DatabaseService] All backup candidates exhausted; restore failed ---');
    } catch (e, stack) {
      logs.add(
          '--- [DatabaseService] Backup restore failed in isolate: $e\n$stack ---');
    }
    return DbRestoreOutcome(logs, archivedPath: archivedPath);
  }

  /// Archives [file] to [archivePath] using rename, falling back to
  /// copy+delete.  If both fail the file is left in place (never bare-deleted:
  /// a corrupt DB may still be manually salvageable).  Logs outcomes and
  /// returns whether the archive now exists.  The main-DB caller treats
  /// `false` as "abort the restore".
  static bool _archiveOrDelete(
      File file, String archivePath, List<String> logs) {
    // 1. Atomic rename (preferred).
    try {
      file.renameSync(archivePath);
      return true;
    } catch (_) {
      // Cross-drive on Windows or cross-mount-point on POSIX can fail here.
    }
    // 2. Copy then delete (works across filesystems).
    try {
      file.copySync(archivePath);
      file.deleteSync();
      return true;
    } catch (_) {
      // If copy also fails (e.g. read error on the corrupt file) fall through.
    }
    // 3. Leave the file in place. Deliberately NOT deleting it: it may be
    // the user's only remaining copy of their metadata and may be manually
    // salvageable.
    logs.add(
        '--- [DatabaseService] Warning: could not archive a database file; leaving it in place ---');
    return false;
  }

  /// Deletes [file] if it exists, logging a warning (not an error) if
  /// deletion fails.  Used for best-effort WAL/SHM sidecar cleanup.
  static void _deleteIgnoringErrors(File file, List<String> logs) {
    try {
      if (file.existsSync()) file.deleteSync();
    } catch (e) {
      logs.add(
          '--- [DatabaseService] Warning: could not delete ${file.path}: $e ---');
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE bookmarks ADD COLUMN position_type TEXT');
      await db
          .execute('ALTER TABLE bookmarks ADD COLUMN position_payload TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE books ADD COLUMN last_position_type TEXT');
      await db
          .execute('ALTER TABLE books ADD COLUMN last_position_payload TEXT');
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE highlights (
          id TEXT PRIMARY KEY,
          book_id TEXT NOT NULL,
          paragraph_index INTEGER NOT NULL,
          start_offset INTEGER NOT NULL,
          end_offset INTEGER NOT NULL,
          selected_text TEXT NOT NULL,
          color_code TEXT NOT NULL,
          note TEXT,
          created_at INTEGER,
          updated_at INTEGER,
          FOREIGN KEY(book_id) REFERENCES books(id) ON DELETE CASCADE
        )
      '''); // Closing the CREATE TABLE statement
    }
    if (oldVersion < 5) {
      await db.execute(
          'ALTER TABLE highlights ADD COLUMN pre_context TEXT DEFAULT ""');
      await db.execute(
          'ALTER TABLE highlights ADD COLUMN post_context TEXT DEFAULT ""');
      await db.execute(
          'ALTER TABLE highlights ADD COLUMN is_healed INTEGER DEFAULT 0');
    }
    if (oldVersion < 6) {
      await db.execute('ALTER TABLE books ADD COLUMN content_signature TEXT');
    }
    if (oldVersion < 7) {
      await db.execute(
          "ALTER TABLE books ADD COLUMN storage_type TEXT DEFAULT 'external_path'");
    }
    if (oldVersion < 8) {
      await db.execute(
          "ALTER TABLE books ADD COLUMN source_type TEXT DEFAULT 'file_path'");
    }
    if (oldVersion < 9) {
      // Hot-path indexes: highlights/bookmarks were doing full table scans on
      // every chapter switch on large libraries, and the bookshelf query
      // filters by (is_private, last_read_at).
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_highlights_book ON highlights(book_id, paragraph_index, start_offset)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_bookmarks_book ON bookmarks(book_id, page_index)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_books_privacy_last_read ON books(is_private, last_read_at)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_books_privacy_added_at ON books(is_private, added_at)');
    }
    if (oldVersion < 10) {
      // Both nullable: null already means "not finished" / "no tags", so no
      // backfill. Rollback: an older build ignores the extra columns, but
      // sqflite refuses a lower version unless user_version is reset to 9.
      await db.execute('ALTER TABLE books ADD COLUMN finished_at INTEGER');
      await db.execute('ALTER TABLE books ADD COLUMN tags TEXT');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Books Table
    // cover_path: file name of a cover the user chose (BookCoverStore). Null
    // for extracted covers, which BookCoverCache keys by book id. tags: JSON
    // list (Book.encodeTags).
    await db.execute('''
      CREATE TABLE books (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        author TEXT,
        file_path TEXT NOT NULL,
        source_type TEXT NOT NULL DEFAULT 'file_path',
        cover_path TEXT,
        format TEXT NOT NULL,
        title_sort_key TEXT,
        is_private INTEGER DEFAULT 0,
        total_pages INTEGER,
        current_progress REAL DEFAULT 0,
        last_read_at INTEGER,
        added_at INTEGER,
        last_position_type TEXT,
        last_position_payload TEXT,
        content_signature TEXT,
        storage_type TEXT NOT NULL DEFAULT 'external_path',
        finished_at INTEGER,
        tags TEXT
      )
    ''');

    // 2. Bookmarks Table
    await db.execute('''
      CREATE TABLE bookmarks (
        id TEXT PRIMARY KEY,
        book_id TEXT NOT NULL,
        page_index INTEGER NOT NULL,
        cfi TEXT,
        content_snippet TEXT,
        note TEXT,
        created_at INTEGER,
        color_code TEXT,
        position_type TEXT,
        position_payload TEXT,
        FOREIGN KEY(book_id) REFERENCES books(id) ON DELETE CASCADE
      )
    ''');

    // 3. Stats Table — UNUSED. The reading-stats feature was never wired up
    // (no reads or writes anywhere; the in-memory second counter was removed
    // in 2026-07 dead-code cleanup). The table stays because §2.4 forbids
    // dropping user tables in migrations; do not build on it without a plan.
    await db.execute('''
      CREATE TABLE reading_stats (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date_str TEXT NOT NULL,
        duration_seconds INTEGER DEFAULT 0,
        books_opened INTEGER DEFAULT 0
      )
    ''');

    // 4. Highlights Table
    await db.execute('''
      CREATE TABLE highlights (
        id TEXT PRIMARY KEY,
        book_id TEXT NOT NULL,
        paragraph_index INTEGER NOT NULL,
        start_offset INTEGER NOT NULL,
        end_offset INTEGER NOT NULL,
        selected_text TEXT NOT NULL,
        color_code TEXT NOT NULL,
        note TEXT,
        created_at INTEGER,
        updated_at INTEGER,
        pre_context TEXT DEFAULT '',
        post_context TEXT DEFAULT '',
        is_healed INTEGER DEFAULT 0,
        FOREIGN KEY(book_id) REFERENCES books(id) ON DELETE CASCADE
      )
    ''');
  }

  // --- CRUD Helpers (Base) ---

  Future<void> insertBook(Map<String, dynamic> bookData) async {
    final db = await database;
    final payload = Map<String, dynamic>.from(bookData);
    payload['added_at'] ??= DateTime.now().millisecondsSinceEpoch;
    final title = payload['title'] as String?;
    if (title != null && title.isNotEmpty) {
      payload['title_sort_key'] ??= buildTitleSortKey(title);
    }
    // Deliberately NOT using ConflictAlgorithm.replace: REPLACE on a books
    // row fires the FK ON DELETE CASCADE path and silently deletes every
    // highlight and bookmark the user ever made for that book.  The import
    // pipeline already de-duplicates via BookImportFingerprint, so a real
    // duplicate here is a bug and we want it to be loud, not destructive.
    await db.insert('books', payload,
        conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<List<Map<String, dynamic>>> getBooks({
    bool isPrivate = false,
    String orderBy = 'last_read_at DESC',
  }) async {
    final db = await database;
    // 0 = false, 1 = true
    return await db.query(
      'books',
      where: 'is_private = ?',
      whereArgs: [isPrivate ? 1 : 0],
      orderBy: orderBy,
    );
  }

  /// Adds all of [books] or, when one fails, none.
  Future<void> insertBooks(List<Map<String, dynamic>> books) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final book in books) {
        batch.insert('books', book);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Map<String, dynamic>>> getBookImportEntries() async {
    final db = await database;
    return await db.query(
      'books',
      columns: [
        'id',
        'file_path',
        'source_type',
        'content_signature',
        'storage_type'
      ],
    );
  }

  Future<void> updateBookContentSignature(
      String bookId, String contentSignature) async {
    final db = await database;
    await db.update(
      'books',
      {'content_signature': contentSignature},
      where: 'id = ?',
      whereArgs: [bookId],
    );
  }

  /// Points an existing book at a new source file. Touches only the three
  /// source columns so progress, bookmarks, highlights and `is_private` keep
  /// belonging to the same book id.
  Future<void> relinkBookSource(
    String bookId, {
    required String locator,
    required String sourceType,
    required String storageType,
  }) async {
    final db = await database;
    await db.update(
      'books',
      {
        'file_path': locator,
        'source_type': sourceType,
        'storage_type': storageType,
      },
      where: 'id = ?',
      whereArgs: [bookId],
    );
  }

  Future<Set<String>> getAllBookFilenames() async {
    final db = await database;
    final results = await db.query(
      'books',
      columns: ['file_path'],
    );

    return results.map((row) => basename(row['file_path'] as String)).toSet();
  }

  Future<Map<String, dynamic>?> getBookById(String bookId) async {
    final db = await database;
    final results = await db.query(
      'books',
      where: 'id = ?',
      whereArgs: [bookId],
    );
    return results.isEmpty ? null : results.first;
  }

  @Deprecated(
    'Use deleteBooksWithAssociatedData or the bookshelf delete flow instead.',
  )
  Future<void> deleteBook(String bookId) async {
    await deleteBooksWithAssociatedData([bookId]);
  }

  @Deprecated(
    'Use deleteBooksWithAssociatedData or the bookshelf delete flow instead.',
  )
  Future<void> deleteBooks(List<String> bookIds) async {
    await deleteBooksWithAssociatedData(bookIds);
  }

  Future<void> updateBook(String bookId, Map<String, dynamic> data) async {
    final db = await database;
    final payload = Map<String, dynamic>.from(data);
    final title = payload['title'] as String?;
    if (title != null && title.isNotEmpty) {
      payload['title_sort_key'] ??= buildTitleSortKey(title);
    }
    await db.update(
      'books',
      payload,
      where: 'id = ?',
      whereArgs: [bookId],
    );
  }

  Future<void> updateBookPrivacy(String bookId, bool isPrivate) async {
    final db = await database;
    await db.update(
      'books',
      {'is_private': isPrivate ? 1 : 0},
      where: 'id = ?',
      whereArgs: [bookId],
    );
  }

  /// Batch-updates privacy flag for many books in a single transaction.
  Future<void> updateBooksPrivacy(List<String> bookIds, bool isPrivate) async {
    if (bookIds.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final id in bookIds) {
        batch.update(
          'books',
          {'is_private': isPrivate ? 1 : 0},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Marks books finished now, or not finished.
  Future<void> updateBooksFinished(List<String> bookIds, bool finished) =>
      _updateBooks({
        for (final id in bookIds)
          id: {
            'finished_at':
                finished ? DateTime.now().millisecondsSinceEpoch : null
          }
      });

  /// Writes each book's encoded tag list ([Book.encodeTags]).
  Future<void> updateBooksTags(Map<String, String?> tagsById) =>
      _updateBooks({
        for (final entry in tagsById.entries) entry.key: {'tags': entry.value}
      });

  Future<void> _updateBooks(Map<String, Map<String, Object?>> byId) async {
    if (byId.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final entry in byId.entries) {
        batch.update('books', entry.value,
            where: 'id = ?', whereArgs: [entry.key]);
      }
      await batch.commit(noResult: true);
    });
  }

  // --- Bookmarks CRUD ---

  Future<void> insertBookmark(Map<String, dynamic> bookmarkData) async {
    final db = await database;
    await db.insert('bookmarks', bookmarkData,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateBookmark(String id, Map<String, dynamic> data) async {
    final db = await database;
    await db.update('bookmarks', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getBookmarks(String bookId) async {
    final db = await database;
    return await db.query('bookmarks',
        where: 'book_id = ?', whereArgs: [bookId], orderBy: 'page_index ASC');
  }

  Future<void> deleteBookmark(String id) async {
    final db = await database;
    await db.delete('bookmarks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteBookmarksForBook(String bookId) async {
    final db = await database;
    await db.delete('bookmarks', where: 'book_id = ?', whereArgs: [bookId]);
  }

  /// Preferred safe deletion path for books and their associated metadata.
  Future<void> deleteBooksWithAssociatedData(List<String> bookIds) async {
    if (bookIds.isEmpty) return;

    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final id in bookIds) {
        batch.delete('bookmarks', where: 'book_id = ?', whereArgs: [id]);
        batch.delete('highlights', where: 'book_id = ?', whereArgs: [id]);
        batch.delete('books', where: 'id = ?', whereArgs: [id]);
      }
      await batch.commit(noResult: true);
    });
  }

  /// Restores a previously deleted batch of books together with their
  /// bookmarks and highlights in a single transaction.
  ///
  /// Used by the bookshelf undo flow so "Undo" brings back the user's notes,
  /// not just the book rows. Row maps must be the exact maps read from the
  /// tables before deletion.
  Future<void> restoreDeletedBooksBatch({
    required List<Map<String, dynamic>> books,
    required List<Map<String, dynamic>> bookmarks,
    required List<Map<String, dynamic>> highlights,
  }) async {
    if (books.isEmpty) return;

    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final book in books) {
        // abort, not replace — same FK-CASCADE trap as insertBook applies.
        batch.insert('books', book, conflictAlgorithm: ConflictAlgorithm.abort);
      }
      for (final bookmark in bookmarks) {
        batch.insert('bookmarks', bookmark,
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final highlight in highlights) {
        batch.insert('highlights', highlight,
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  // --- Reading Position Management ---

  /// Update the last reading position for a book.
  Future<void> updateBookPosition(
      String bookId, String positionType, String positionPayload,
      {double? progress}) async {
    final db = await database;
    final updateData = <String, dynamic>{
      'last_position_type': positionType,
      'last_position_payload': positionPayload,
      'last_read_at': DateTime.now().millisecondsSinceEpoch,
    };

    // Also update progress if provided
    if (progress != null) {
      updateData['current_progress'] = progress;
    }

    await db.update(
      'books',
      updateData,
      where: 'id = ?',
      whereArgs: [bookId],
    );
  }

  /// Get the last reading position for a book.
  Future<Map<String, dynamic>?> getBookPosition(String bookId) async {
    final db = await database;
    final results = await db.query(
      'books',
      columns: ['last_position_type', 'last_position_payload'],
      where: 'id = ?',
      whereArgs: [bookId],
    );

    if (results.isEmpty) return null;

    final row = results.first;
    if (row['last_position_type'] == null ||
        row['last_position_payload'] == null) {
      return null;
    }

    return {
      'position_type': row['last_position_type'],
      'position_payload': row['last_position_payload'],
    };
  }

  // --- Highlights CRUD ---

  Future<void> insertHighlight(Map<String, dynamic> highlightData) async {
    final db = await database;
    await db.insert('highlights', highlightData,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getHighlights(String bookId) async {
    final db = await database;
    return await db.query(
      'highlights',
      where: 'book_id = ?',
      whereArgs: [bookId],
      orderBy: 'paragraph_index ASC, start_offset ASC',
    );
  }

  /// [note]: null leaves the stored note unchanged (colour-only edits);
  /// an empty string clears it (stored as NULL).
  Future<void> updateHighlight(String id,
      {String? note, String? colorCode}) async {
    final db = await database;
    final Map<String, dynamic> values = {
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    };
    if (note != null) values['note'] = note.isEmpty ? null : note;
    if (colorCode != null) values['color_code'] = colorCode;

    await db.update(
      'highlights',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteHighlight(String id) async {
    final db = await database;
    await db.delete('highlights', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteHighlightsForBook(String bookId) async {
    final db = await database;
    await db.delete('highlights', where: 'book_id = ?', whereArgs: [bookId]);
  }

  /// Fire-and-forget healed offset writeback; should not block the UI.
  ///
  /// [paragraphIndex] is set when the healer found the text in a neighbouring
  /// paragraph (enumeration shift); omitted, the row keeps its paragraph.
  Future<void> updateHighlightHealedOffset(
      String id, int newStart, int newEnd,
      {int? paragraphIndex}) async {
    final db = await database;
    await db.update(
      'highlights',
      {
        if (paragraphIndex != null) 'paragraph_index': paragraphIndex,
        'start_offset': newStart,
        'end_offset': newEnd,
        'is_healed': 1,
        'updated_at': DateTime.now().millisecondsSinceEpoch
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    debugPrint(
        '--- [DatabaseService] Highlight healed offset persisted: id=$id, newStart=$newStart ---');
  }

  // --- Full-dataset export queries (For Global Export) ---

  Future<List<Map<String, dynamic>>> getAllBooks() async {
    final db = await database;
    return await db.query('books');
  }

  Future<List<Map<String, dynamic>>> getAllBookmarks() async {
    final db = await database;
    return await db.query('bookmarks');
  }

  Future<List<Map<String, dynamic>>> getAllHighlights() async {
    final db = await database;
    return await db.query('highlights');
  }

  /// Batch restore entry point v3: logical metadata sync by content_signature.
  ///
  /// Core contract (AGENTS.md §3.5.5):
  ///   - Never INSERT a new book here; only UPDATE metadata for existing local books.
  ///     Books found again in a folder are added first, by
  ///     BackupRecoveryService.restoreFromFolder, and then come through here.
  ///   - Primary match key is `content_signature` — a SAMPLED fingerprint,
  ///     not a full-file hash: SHA-256 over `nyan-read-v1|ext|size|` + the
  ///     first and last 64 KB of the file (see
  ///     BookImportFingerprint._buildSignature). Same-size files that agree
  ///     on both 64 KB windows but differ in the middle therefore collide;
  ///     accepted trade-off for import-time speed on large books. It still
  ///     survives file renames / retitles (extension + size + content
  ///     windows are unchanged), so a renamed book gets its highlights back
  ///     and two same-titled books no longer cross-contaminate notes.
  ///   - Title fallback **only** against local books that have no signature
  ///     (backfill pending or failed) and only when exactly one such local
  ///     book has that title. A local book that already has a different
  ///     signature is a different book, even if the title matches. Each
  ///     local book is matched at most once per restore. Fallback hits are
  ///     logged with `[Restore][legacy]`.
  ///   - Progress fields are overwritten only by a strictly newer backup
  ///     (`last_read_at`); highlights/bookmarks are restored regardless.
  ///   - A newer backup matched by signature also brings back an edited title
  ///     and author. "Finished" and tags are filled in only where the local
  ///     book has none.
  ///   - Rebind matched highlights/bookmarks to the local UUID before upsert.
  ///   - `is_private` is only ever tightened: a backup `is_private = 1` sets a
  ///     local public book private; a local private book is never made public.
  ///   - Returns a [RestoreResult]; a matched book with nothing to write is
  ///     counted in `matched` but not `written`, so `written == 0` can mean
  ///     "matched, but local progress was newer".
  Future<RestoreResult> restoreDataBatch(Map<String, dynamic> parsedJson) async {
    final db = await database;

    // 1. Build TWO local indexes: the primary one keyed by content_signature,
    //    and a secondary one keyed by title for legacy fallback. Books with
    //    a null signature are only reachable via the title index.
    final localBooksRaw = await db.query('books');
    final localById = {for (final row in localBooksRaw) row['id']: row};
    final Map<String, String> localBySignature = {};
    final Map<String, List<String>> unsignedByTitle = {};
    final Map<String, int?> localLastRead = {};
    final Set<String> localPrivate = {};
    final Set<String> claimed = {};
    for (final row in localBooksRaw) {
      final id = row['id'] as String?;
      if (id == null) continue;
      final sig = row['content_signature'] as String?;
      localLastRead[id] = (row['last_read_at'] as num?)?.toInt();
      if ((row['is_private'] as num?)?.toInt() == 1) localPrivate.add(id);
      if (sig != null && sig.isNotEmpty) {
        localBySignature[sig] = id;
      } else {
        final title = row['title'] as String?;
        if (title != null && title.isNotEmpty) {
          unsignedByTitle.putIfAbsent(title, () => []).add(id);
        }
      }
    }

    // [Schema self-heal] Read actual child-table columns to avoid crashes on unexpected schema drift.
    Future<Set<String>> getValidColumns(String table) async {
      final pragma = await db.rawQuery('PRAGMA table_info($table)');
      return pragma.map((row) => row['name'] as String).toSet();
    }

    final validHighlightCols = await getValidColumns('highlights');
    final validBookmarkCols = await getValidColumns('bookmarks');

    Map<String, dynamic> sanitize(
            Map<String, dynamic> raw, Set<String> validCols) =>
        Map.fromEntries(raw.entries.where((e) => validCols.contains(e.key)));

    final batch = db.batch();
    int syncedBookCount = 0;
    int matchedCount = 0;
    int unmatchedCount = 0;
    int movedToPrivateCount = 0;
    int legacyFallbackCount = 0;

    final books = (parsedJson['books'] as List?) ?? [];
    for (final book in books) {
      if (book is! Map<String, dynamic>) continue;

      final title = book['title'] as String?;
      final signature = book['content_signature'] as String?;

      // 2. Match by signature; otherwise fall back to a unique *unsigned*
      //    local title. Skip if no target row.
      String? localBookId;
      bool matchedByLegacy = false;
      if (signature != null && signature.isNotEmpty) {
        localBookId = localBySignature[signature];
      }
      if (localBookId == null && title != null && title.isNotEmpty) {
        final candidates = unsignedByTitle[title];
        if (candidates != null && candidates.length == 1) {
          localBookId = candidates.single;
          matchedByLegacy = true;
        }
      }
      if (localBookId != null && !claimed.add(localBookId)) {
        // Duplicate backup entry for a book already restored: the local book
        // exists, so it is neither matched again nor "missing on this device".
        debugPrint('--- [Restore] Skip book, local match already used ---');
        continue;
      }
      if (localBookId == null) {
        // Never log the title here: it may belong to a private-shelf book.
        debugPrint('--- [Restore] Skip book with no local match ---');
        unmatchedCount++;
        continue;
      }
      matchedCount++;

      // 3. Only update progress metadata; never rewrite id or file_path.
      final backupReadAt = (book['last_read_at'] as num?)?.toInt();
      final localReadAt = localLastRead[localBookId];
      final backupIsNewer = backupReadAt != null &&
          (localReadAt == null || backupReadAt > localReadAt);
      final progressUpdate = <String, dynamic>{};
      if (backupIsNewer && book['current_progress'] != null) {
        progressUpdate['current_progress'] = book['current_progress'];
      }
      if (backupIsNewer && book['last_position_type'] != null) {
        progressUpdate['last_position_type'] = book['last_position_type'];
      }
      if (backupIsNewer && book['last_position_payload'] != null) {
        progressUpdate['last_position_payload'] = book['last_position_payload'];
      }
      if (backupIsNewer) {
        progressUpdate['last_read_at'] = backupReadAt;
      }
      final local = localById[localBookId]!;
      if (backupIsNewer && !matchedByLegacy) {
        for (final key in const ['title', 'author']) {
          final value = book[key];
          if (value is String && value.isNotEmpty && value != local[key]) {
            progressUpdate[key] = value;
            if (key == 'title' && local.containsKey('title_sort_key')) {
              progressUpdate['title_sort_key'] = buildTitleSortKey(value);
            }
          }
        }
      }
      final finishedAt = book['finished_at'];
      if (finishedAt is int && local['finished_at'] == null) {
        progressUpdate['finished_at'] = finishedAt;
      }
      final tags = Book.decodeTags(book['tags']);
      if (tags.isNotEmpty && Book.decodeTags(local['tags']).isEmpty) {
        progressUpdate['tags'] = Book.encodeTags(tags);
      }
      // Tighten only: a backup-private book must not stay public here, but a
      // local private book is never exposed by an older backup.
      if ((book['is_private'] as num?)?.toInt() == 1 &&
          !localPrivate.contains(localBookId)) {
        progressUpdate['is_private'] = 1;
        movedToPrivateCount++;
      }

      // Counts only books that actually changed, so a restore that kept every
      // local progress and had no notes reports 0 instead of "restored N".
      var wrote = false;
      if (progressUpdate.isNotEmpty) {
        batch.update('books', progressUpdate,
            where: 'id = ?', whereArgs: [localBookId]);
        wrote = true;
      }

      // 4. Rebind highlights/bookmarks book_id to the local UUID before upsert.
      final highlights = (book['highlights'] as List?) ?? [];
      for (final h in highlights) {
        if (h is Map<String, dynamic>) {
          wrote = true;
          final sanitized = sanitize(
            Map<String, dynamic>.from(h)..['book_id'] = localBookId,
            validHighlightCols,
          );
          batch.insert('highlights', sanitized,
              conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      final bookmarks = (book['bookmarks'] as List?) ?? [];
      for (final b in bookmarks) {
        if (b is Map<String, dynamic>) {
          wrote = true;
          final sanitized = sanitize(
            Map<String, dynamic>.from(b)..['book_id'] = localBookId,
            validBookmarkCols,
          );
          batch.insert('bookmarks', sanitized,
              conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      if (matchedByLegacy) legacyFallbackCount++;
      debugPrint(
          '--- [Restore]${matchedByLegacy ? '[legacy] Title-fallback' : ' Signature'} matched $localBookId, ${wrote ? 'wrote data' : 'nothing to write'} ---');
      if (wrote) syncedBookCount++;
    }

    // 5. noResult: true avoids returning rowIds for every row and reduces memory pressure.
    await batch.commit(noResult: true);
    if (legacyFallbackCount > 0) {
      debugPrint(
          '--- [DatabaseService] Logical restore finished: $syncedBookCount books synced (including $legacyFallbackCount legacy title fallbacks) ---');
    } else {
      debugPrint(
          '--- [DatabaseService] Logical restore finished: $syncedBookCount books synced into local assets ---');
    }
    return RestoreResult(
      matched: matchedCount,
      written: syncedBookCount,
      unmatched: unmatchedCount,
      movedToPrivate: movedToPrivateCount,
    );
  }
}

/// Outcome of [DatabaseService.restoreDataBatch].
///
/// Counts are in books, never titles: backups may contain private-shelf
/// titles and the UI only needs numbers.
class RestoreResult {
  const RestoreResult({
    required this.matched,
    required this.written,
    required this.unmatched,
    this.movedToPrivate = 0,
  });

  /// Backup books that found a local book.
  final int matched;

  /// Matched books where progress, highlights, bookmarks or `is_private`
  /// were actually written (a subset of [matched]).
  final int written;

  /// Backup books with no local book to restore into.
  final int unmatched;

  /// Local books set private to follow the backup (a subset of [written]).
  final int movedToPrivate;
}

/// Isolate-safe DTO for the cold-backup restore helper.  We collect logs in
/// the helper isolate and replay them on the main isolate because
/// `debugPrint` inside an isolate does not flush to IDE consoles on every
/// platform.
class DbRestoreOutcome {
  DbRestoreOutcome(this.logs, {this.restoredFromPath, this.archivedPath});
  final List<String> logs;

  /// Where the original main DB was archived this round, or null when the
  /// main file was absent / could not be archived. The caller puts it back
  /// if the whole restore ends without a usable database.
  final String? archivedPath;

  /// Path of the snapshot the main DB was restored from, or null when no
  /// candidate could be restored. The caller quick_checks the restored file
  /// and quarantines this snapshot when the check fails.
  final String? restoredFromPath;
}

/// Lightweight record used inside [runRestoreFromBackup] to
/// represent a backup candidate from either the new flat-file or legacy
/// triad-directory format.  Never crosses an isolate boundary.
class _BackupCandidate {
  const _BackupCandidate({required this.file, required this.modified});
  final File file;
  final DateTime modified;
}
