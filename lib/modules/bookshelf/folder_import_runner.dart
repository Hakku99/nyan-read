/// Sequential loop behind library-folder import, split out so the cancel and
/// progress rules can be tested without the shelf screen.
library;

import '../../core/models/book.dart';

/// `relinked`: the file matched an existing book whose source had gone
/// unreadable, so that book now points at the new source (no new row).
enum ImportOutcome { imported, skipped, relinked, failed }

class ImportResult {
  const ImportResult({
    required this.imported,
    required this.skipped,
    this.stoppedEarly = false,
    this.relinked = 0,
    this.failed = 0,
  });

  final int imported;
  final int skipped;
  final int relinked;
  final int failed;

  /// True only when a cancel actually left documents unprocessed; a cancel
  /// that arrives while the last book is in flight is not "early".
  final bool stoppedEarly;
}

/// The library folders (tree URIs) that [books] were imported from.
///
/// Taken from the books, not from the system's list of granted folders: a
/// provider may record a grant under another form of the URI than the one it
/// handed out, and the books also say which shelf a folder belongs to.
List<String> libraryFoldersOf(Iterable<Book> books) => {
      for (final book in books)
        if (book.isAndroidTreeUri && book.sourceLocator.contains('/document/'))
          book.sourceLocator
              .substring(0, book.sourceLocator.indexOf('/document/')),
    }.toList();

/// Joins the non-empty [parts] of an import-result toast description with a
/// space, or null when there is nothing to say. Used so the "re-linked" note
/// never displaces the "cancelled" note: a cancel that left files behind must
/// not read like a full import.
String? joinToastDescription(Iterable<String?> parts) {
  final kept = parts.whereType<String>().where((p) => p.isNotEmpty);
  return kept.isEmpty ? null : kept.join(' ');
}

/// Imports [docs] one by one. [isCancelled] is checked before each document,
/// so the one in flight always finishes and earlier imports are kept.
/// Documents without a usable uri/name count as failed, without a progress call.
Future<ImportResult> importFolderDocs(
  List<Map<Object?, Object?>> docs, {
  required bool Function() isCancelled,
  required void Function(int current, String name) onProgress,
  required Future<ImportOutcome> Function(String uri, String name) importOne,
}) async {
  var imported = 0;
  var skipped = 0;
  var relinked = 0;
  var failed = 0;
  var stoppedEarly = false;
  for (var i = 0; i < docs.length; i++) {
    if (isCancelled()) {
      stoppedEarly = true;
      break;
    }
    final uri = docs[i]['uri'] as String?;
    final name = docs[i]['name'] as String?;
    if (uri == null || uri.isEmpty || name == null || name.isEmpty) {
      failed++;
      continue;
    }
    onProgress(i + 1, name);
    final outcome = await importOne(uri, name);
    if (outcome == ImportOutcome.imported) imported++;
    if (outcome == ImportOutcome.skipped) skipped++;
    if (outcome == ImportOutcome.relinked) relinked++;
    if (outcome == ImportOutcome.failed) failed++;
  }
  return ImportResult(
    imported: imported,
    skipped: skipped,
    relinked: relinked,
    failed: failed,
    stoppedEarly: stoppedEarly,
  );
}
