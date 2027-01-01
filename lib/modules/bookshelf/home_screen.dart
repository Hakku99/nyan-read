import 'dart:async' show unawaited;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

import '../../core/services/database_service.dart';
import '../../core/services/feature_manager.dart';
import '../../core/services/privacy_screen_service.dart';
import '../../core/services/riverpod_providers.dart';
import '../../core/services/bookshelf_preferences_service.dart';
import '../../core/models/book.dart';
import '../../core/theme/nyan_spacing.dart';
import '../../core/theme/nyan_typography.dart';
import '../../core/ui/components/components.dart';
import '../../core/ui/components/nyan_floating.dart';
import '../../core/utils/own_book_covers.dart';
import 'widgets/book_list_row.dart';
import 'widgets/delete_books_sheet.dart';
import 'widgets/select_action_bar.dart';
import '../../core/ui/nyan_sheet.dart';
import '../../core/ui/nyan_theme_context.dart';
import 'package:go_router/go_router.dart';
import '../settings/settings_page.dart';
import '../ads/ads_ui.dart';
import '../notes/annotations_load_error.dart';
import '../privacy/privacy_lock_service.dart';
import '../../core/ui/nyan_icons.dart';
import '../../core/utils/book_import_fingerprint.dart';
import '../../core/utils/book_sandbox_copier.dart';
import '../../core/utils/book_source_access.dart';
import '../../core/utils/book_source_platform.dart';
import '../../core/utils/snackbar_utils.dart';
import '../../core/utils/system_channel.dart';
import '../../core/utils/title_sort_key.dart';
import 'book_details_page.dart';
import 'folder_import_runner.dart';
import 'widgets/book_tags_sheet.dart';
import 'widgets/import_book_sheet.dart';
import 'widgets/bookshelf_sort_sheet.dart';
import '../../core/ui/components/segmented_tab_control.dart';
import 'book_search_page.dart';
import 'epub_metadata_reader.dart';
import 'bookshelf_view_model.dart';
import 'bookshelf_view_model_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Asked before back closes the app: multi-select is left first.
  static bool mayLeave(BuildContext context) {
    final vm = ProviderScope.containerOf(context, listen: false)
        .read(bookshelfViewModelRpProvider);
    if (!vm.isSelectionMode) return true;
    vm.toggleSelectionMode(active: false);
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NyanPaperPage(child: _HomeScreenContent(appContext: context));
}

class _HomeScreenContent extends ConsumerStatefulWidget {
  const _HomeScreenContent({required this.appContext});

  /// Above the look of this page, for the PIN pages and sheets, which have not
  /// moved over to it yet.
  final BuildContext appContext;

  @override
  ConsumerState<_HomeScreenContent> createState() => _HomeScreenContentState();
}

class _HomeScreenContentState extends ConsumerState<_HomeScreenContent>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late final BookshelfPreferencesService _prefs;
  bool _isHeroCollapsed = false;
  bool _adDismissed = false;

  BookshelfViewModel get _vm => ref.read(bookshelfViewModelRpProvider);

  @override
  void initState() {
    super.initState();
    _prefs = ref.read(bookshelfPreferencesRpProvider);
    _isHeroCollapsed = _prefs.heroCollapsed;
    _tabController = TabController(length: 2, vsync: this);
    // Private-tab screens are secure (FLAG_SECURE); public tab stays capturable.
    _featureManager = ref.read(featureManagerRpProvider);
    _privacyScreen = ref.read(privacyScreenRpProvider);
    _featureManager.addListener(_syncPrivacyHold);
    _tabController.addListener(_syncPrivacyHold);
    _syncPrivacyHold();
    // Captured so dispose() need not touch `ref`.
    _shelfVm = _vm..onFileDeletionFailed = _onFileDeletionFailed;
    SystemChannel.listenForOpenedDocuments(_openIncomingDocument);
    // Cold start: the document that launched the app is already waiting.
    WidgetsBinding.instance.addPostFrameCallback((_) => _openIncomingDocument());
  }

  late final BookshelfViewModel _shelfVm;

  /// "Open with Nyan Read": adds the document to the public shelf (unless it is
  /// already there) and opens it. The other app's read grant is temporary, so
  /// the book is copied into the app-owned library.
  Future<void> _openIncomingDocument() async {
    if (!mounted) return;
    final loc = AppLocalizations.of(context)!;
    OpenedDocument? document;
    try {
      document = await SystemChannel.takeOpenedDocument();
      if (document == null || !mounted) return;
      final name = document.name;
      if (!const {'.txt', '.epub', '.pdf'}
          .contains(path.extension(name).toLowerCase())) {
        _showOpenFailed(loc.openDocumentUnsupported);
        return;
      }

      final db = ref.read(databaseServiceRpProvider);
      final index = await BookImportFingerprint.buildExistingIndex(db);
      final signature = await BookImportFingerprint.computeForSource(
        sourceType: BookSourceType.filePath,
        sourceLocator: document.path,
        locatorHint: name,
      );
      final known = index.booksBySignature[signature] ?? const [];
      String? bookId;
      for (final ref in known) {
        if (await BookSourceAccess.isAvailableFor(
            sourceType: ref.sourceType, sourceLocator: ref.sourceLocator)) {
          bookId = ref.bookId;
          break;
        }
      }
      if (bookId == null) {
        final copy = await BookSandboxCopier.copyIntoLibrary(
          sourcePath: document.path,
          fileName: path.basename(name),
        );
        final outcome = await _importResolvedSource(
          db: db,
          importSource: _ImportedBookSource(
            sourceLocator: copy,
            sourceType: BookSourceType.filePath,
            displayName: path.basename(name),
            signatureHint: copy,
            storageType: BookStorageType.appPrivateCopy,
          ),
          knownLocators: {...index.normalizedLocators},
          knownSignatures: {...index.signatures},
          knownBooks: copyBooksBySignature(index.booksBySignature),
          isPrivate: false,
        );
        final entries = await db.getBookImportEntries();
        for (final row in entries) {
          if (row['file_path'] == copy) bookId = row['id'] as String?;
        }
        if (bookId == null) {
          debugPrint('Opened document was not imported: ${outcome.name}');
          await File(copy).delete();
        }
      }
      final row = bookId == null ? null : await db.getBookById(bookId);
      if (!mounted) return;
      if (row == null) {
        _showOpenFailed(null);
        return;
      }
      unawaited(_vm.loadBooks()); // Reports its own failures through vm.error.
      if (row['is_private'] == 1 &&
          !ref.read(featureManagerRpProvider).isPrivateShelfUnlocked) {
        // Opening it would walk around the PIN. Same wording as re-importing
        // a duplicate, so it does not say which shelf.
        _toast(context, loc.duplicatesSkipped(1),
            tone: NyanSnackTone.skipped);
        return;
      }
      // Leave whatever is on top (possibly another book) before opening.
      Navigator.of(context).popUntil((route) => route.isFirst);
      unawaited(context.push('/reader/$bookId')); // Completes on close.
    } catch (e) {
      debugPrint('Opening an incoming document failed: ${e.runtimeType}');
      if (mounted) _showOpenFailed(null);
    } finally {
      if (document != null) {
        try {
          await File(document.path).delete();
        } catch (_) {
          // Leftovers age out via the 24h cache scavenger.
        }
      }
    }
  }

  void _showOpenFailed(String? description) => _toast(
        context,
        AppLocalizations.of(context)!.openDocumentFailed,
        description: description,
        tone: NyanSnackTone.error,
      );

  /// Fires when the deferred "also delete files" step (8s after the delete
  /// toast) could not remove some sources, e.g. a SAF provider without
  /// delete support.
  void _onFileDeletionFailed(int count) {
    if (!mounted) return;
    _toast(
      context,
      AppLocalizations.of(context)!.filesNotDeleted(count),
      tone: NyanSnackTone.error,
    );
  }

  late final FeatureManager _featureManager;
  late final PrivacyScreenService _privacyScreen;

  void _syncPrivacyHold() {
    if (_featureManager.isPrivateShelfUnlocked && _tabController.index == 1) {
      _privacyScreen.acquire(this);
    } else {
      _privacyScreen.release(this);
    }
  }

  @override
  void dispose() {
    SystemChannel.listenForOpenedDocuments(null);
    // Only if still ours: a newer shelf screen may have registered its own
    // handler on the app-lifetime view model before this one is disposed.
    if (_shelfVm.onFileDeletionFailed == _onFileDeletionFailed) {
      _shelfVm.onFileDeletionFailed = null;
    }
    _featureManager.removeListener(_syncPrivacyHold);
    _tabController.removeListener(_syncPrivacyHold);
    _privacyScreen.release(this);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _deleteSelectedBooks(BuildContext context) async {
    final vm = _vm;
    if (vm.selectedCount == 0) return;

    final deletedCount = vm.selectedCount;
    final books = vm.selectedBooks;

    // U21 spec: bottom sheet confirm with book list + "also delete files" toggle.
    final result = await showNyanSheet<({bool confirmed, bool alsoDeleteFiles})>(
      context: context,
      isDismissible: false,
      builder: (sheetCtx) => DeleteBooksSheetContent(
        books: books,
        initialAlsoDeleteFiles: _prefs.deleteFilesOnRemove,
        onDelete: (alsoDelete) =>
            Navigator.pop(sheetCtx, (confirmed: true, alsoDeleteFiles: alsoDelete)),
        onCancel: () =>
            Navigator.pop(sheetCtx, (confirmed: false, alsoDeleteFiles: false)),
      ),
    );

    if (result == null || !result.confirmed || !context.mounted) return;

    final loc = AppLocalizations.of(context)!;

    // Show loading toast while deletion is in flight.
    _toast(
      context,
      loc.deletedBooks(deletedCount),
      tone: NyanSnackTone.loading,
    );

    try {
      await vm.deleteSelectedBooks(result.alsoDeleteFiles);
      // ponytail: intentionally not gated on context.mounted — the loading
      // toast above is already active, so SnackBarUtils.show() takes the
      // replace() path and never touches `context`. Gating this on mounted
      // let the loading toast (5min sentinel duration) get stranded on
      // screen whenever the widget unmounted mid-delete.
      _toast(
        context,
        loc.deletedBooks(deletedCount),
        tone: NyanSnackTone.success,
        actionLabel: loc.undo,
        onActionTap: () => _undoDelete(context),
      );
    } catch (e) {
      debugPrint('Deleting books failed: ${e.runtimeType}');
      _toast(
        context,
        loc.errorDeletingBooks,
        tone: NyanSnackTone.error,
      );
    }
  }

  Future<void> _undoDelete(BuildContext context) async {
    SnackBarUtils.dismiss();
    try {
      await _vm.undoLastDelete();
    } catch (e) {
      debugPrint('Undoing a book delete failed: ${e.runtimeType}');
      if (!context.mounted) return;
      _toast(
        context,
        AppLocalizations.of(context)!.undoFailed,
        tone: NyanSnackTone.error,
      );
    }
  }

  Future<void> _editSelectedTags(BuildContext context) async {
    final books = _vm.selectedBooks;
    if (books.isEmpty) return;
    final shared = books
        .map((b) => b.tags.toSet())
        .reduce((common, tags) => common.intersection(tags));
    final chosen = await showBookTagsSheet(
      context: context,
      known: _vm.tagsFor(isPrivate: books.first.isPrivate),
      selected: shared,
    );
    if (chosen == null) return;
    await _runShelfEdit(() => _vm.updateTags(books, shared, chosen));
  }

  Future<void> _toggleFinished(BuildContext context) async {
    final books = _vm.selectedBooks;
    if (books.isEmpty) return;
    final finished = !books.every((b) => b.isFinished);
    await _runShelfEdit(() => _vm.setFinished(books, finished));
  }

  /// Runs a bulk edit, then leaves selection mode.
  Future<void> _runShelfEdit(Future<void> Function() edit) async {
    try {
      await edit();
      _vm.toggleSelectionMode(active: false);
    } catch (e) {
      debugPrint('Shelf edit failed (${e.runtimeType})');
      if (!mounted) return;
      _toast(context, AppLocalizations.of(context)!.bookSaveFailed,
          tone: NyanSnackTone.error);
    }
  }

  Future<void> _moveSelectedBooks(BuildContext context, bool toPrivate) async {
    final vm = _vm;
    if (vm.selectedCount == 0) return;

    try {
      await vm.moveSelectedBooks(toPrivate);
    } catch (e) {
      debugPrint('Moving books failed: ${e.runtimeType}');
      if (!context.mounted) return;
      _toast(
        context,
        AppLocalizations.of(context)!.errorMovingBooks,
        tone: NyanSnackTone.error,
      );
    }
  }

  /// Per-file imports each hold one persisted SAF grant and the system caps
  /// them per app; past this count the folder import (one grant for the whole
  /// folder) is the safer path. Below the cap with margin so the warning
  /// lands before older books start losing access.
  static const int _kGrantWarnThreshold = 100;

  Future<void> _importBook(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;

    if (!kIsWeb && Platform.isAndroid) {
      final grants = await BookSourcePlatform.persistedGrantCount();
      if (!context.mounted) return;
      if (grants > _kGrantWarnThreshold) {
        final useFolder = await showNyanConfirmDialog(
          context,
          title: loc.importGrantWarningTitle,
          description: loc.importGrantWarningBody(grants),
          confirmLabel: loc.importGrantWarningUseFolder,
          cancelLabel: loc.importGrantWarningContinue,
          tone: NyanConfirmTone.warning,
        );
        // null = dismissed outside the dialog: abort rather than guess.
        if (useFolder == null || !context.mounted) return;
        if (useFolder) {
          await _importLibraryFolder(context);
          return;
        }
      }
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowMultiple: true,
      allowedExtensions: ['epub', 'txt', 'pdf'],
    );

    if (result == null || result.files.isEmpty) {
      return;
    }
    if (!context.mounted) return;

    DateTime? loadingShownAt;
    try {
      _toast(
        context,
        loc.importingBooksTitle,
        description: loc.importingBooksSubtitle,
        tone: NyanSnackTone.loading,
      );
      // Anchor the 600ms floor to show() call time — independent of how long
      // the native picker dismiss animation takes.
      loadingShownAt = DateTime.now();
      // Yield until the overlay has rendered its first frame. Without this,
      // rapid I/O-completion events from the import loop can queue ahead of
      // the vsync callback and delay the card entrance animation — especially
      // noticeable when importing many files.
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted) return;

      final db = ref.read(databaseServiceRpProvider);
      final existingIndex = await BookImportFingerprint.buildExistingIndex(db);

      final featureManager = ref.read(featureManagerRpProvider);
      // Private shelf is free-tier (2026-07); the only gate is PIN unlock.
      final isPrivateShelfUnlocked = featureManager.isPrivateShelfUnlocked;
      final isPrivate = isPrivateShelfUnlocked && _tabController.index == 1;

      int successCount = 0;
      int skippedCount = 0;
      int relinkedCount = 0;
      int failedCount = 0;
      final knownSignatures = <String>{...existingIndex.signatures};
      final knownLocators = <String>{...existingIndex.normalizedLocators};
      final knownBooks = copyBooksBySignature(existingIndex.booksBySignature);

      for (final file in result.files) {
        final importSource = await _resolveImportedSource(file);
        if (importSource == null) {
          failedCount++;
          continue;
        }

        final outcome = await _importResolvedSource(
          db: db,
          importSource: importSource,
          knownLocators: knownLocators,
          knownSignatures: knownSignatures,
          knownBooks: knownBooks,
          isPrivate: isPrivate,
          transientFilePath: file.path,
        );
        if (outcome == ImportOutcome.imported) successCount++;
        if (outcome == ImportOutcome.skipped) skippedCount++;
        if (outcome == ImportOutcome.relinked) relinkedCount++;
        if (outcome == ImportOutcome.failed) failedCount++;
      }

      await _cleanupPickerTempFiles();

      if (!context.mounted) return;
      await _awaitMinLoadingDisplay(loadingShownAt);
      if (!context.mounted) return;
      _showImportResult(
        ImportResult(
          imported: successCount,
          skipped: skippedCount,
          relinked: relinkedCount,
          failed: failedCount,
        ),
        isPrivate: isPrivate,
      );
    } catch (e) {
      debugPrint('Import failed: ${e.runtimeType}');
      if (context.mounted && loadingShownAt != null) {
        await _awaitMinLoadingDisplay(loadingShownAt);
      }
      if (context.mounted) {
        _toast(
          context,
          loc.importFailed,
          tone: NyanSnackTone.error,
        );
      }
    }
  }

  /// The one toast that ends an import. Whatever did not make it onto the
  /// shelf is always named: a partial import must not read like a full one.
  /// Counts only, never titles: they could belong to private books while this
  /// import runs on the public shelf.
  void _showImportResult(
    ImportResult result, {
    required bool isPrivate,
    bool truncated = false,
    bool folderMissing = false,
    bool isRescan = false,
  }) {
    final loc = AppLocalizations.of(context)!;
    final ImportResult(:imported, :skipped, :relinked, :failed) = result;
    final cancelled = result.stoppedEarly;

    final (String title, NyanSnackTone tone) = switch (result) {
      _ when imported > 0 => (
          loc.importedBooks(
              imported, isPrivate ? loc.privateShelf : loc.publicShelf),
          NyanSnackTone.success
        ),
      _ when relinked > 0 => (
          loc.booksRelinked(relinked),
          NyanSnackTone.success
        ),
      _ when skipped > 0 => (
          isRescan ? loc.libraryRescanNothingNew : loc.duplicatesSkipped(skipped),
          NyanSnackTone.skipped
        ),
      _ when cancelled => (loc.importCancelled, NyanSnackTone.skipped),
      _ => (loc.importNothingSucceeded(failed), NyanSnackTone.error),
    };
    final titleIsFailure = tone == NyanSnackTone.error;
    _toast(
      context,
      title,
      description: joinToastDescription([
        if (imported > 0 && relinked > 0) loc.booksRelinked(relinked),
        if (failed > 0 && !titleIsFailure) loc.importSomeFailed(failed),
        if (truncated) loc.libraryFolderTruncated,
        if (folderMissing) loc.libraryFolderSomeUnreadable,
        if (cancelled && title != loc.importCancelled) loc.importCancelled,
      ]),
      tone: tone,
    );

    // Reports its own failures through the view model.
    if (imported > 0 || relinked > 0) unawaited(_vm.loadBooks());
  }

  /// Waits until [shownAt] is at least 600ms in the past.
  ///
  /// 600ms accounts for: native picker dismiss animation (~300ms on iOS) +
  /// card entrance animation (220ms) + minimum perception window. Since
  /// [shownAt] is anchored to when [SnackBarUtils.show] is called (before the
  /// import work), the floor ensures the loading toast has been visible long
  /// enough for the user to register it before the result toast appears.
  static Future<void> _awaitMinLoadingDisplay(DateTime? shownAt) async {
    if (shownAt == null) return;
    const floor = Duration(milliseconds: 600);
    final remaining = floor - DateTime.now().difference(shownAt);
    if (remaining > Duration.zero) await Future.delayed(remaining);
  }

  /// Shared per-source import core for both the file-picker and
  /// library-folder flows: fingerprint dedupe → Book row insert. Mutates the
  /// known-sets so a batch also dedupes against itself; failures are logged
  /// and reported as [ImportOutcome.failed].
  Future<ImportOutcome> _importResolvedSource({
    required DatabaseService db,
    required _ImportedBookSource importSource,
    required Set<String> knownLocators,
    required Set<String> knownSignatures,
    required Map<String, List<BookSourceRef>> knownBooks,
    required bool isPrivate,
    String? transientFilePath,
  }) async {
    try {
      final fileName = importSource.displayName;
      final addedAt = DateTime.now().millisecondsSinceEpoch;
      final normalizedSourceLocator = BookImportFingerprint.normalizeLocator(
        importSource.sourceType,
        importSource.sourceLocator,
      );
      // The very same source: a duplicate whatever it contains, and its grant
      // was already re-persisted upstream. Checked before reading the file, so
      // rescanning a folder costs nothing for books already on the shelf.
      if (knownLocators.contains(normalizedSourceLocator)) {
        return ImportOutcome.skipped;
      }
      final contentSignature = await BookImportFingerprint.computeForSource(
        sourceType: importSource.sourceType,
        sourceLocator: importSource.sourceLocator,
        locatorHint: importSource.signatureHint,
        transientFilePath: transientFilePath,
      );

      if (contentSignature != null &&
          knownSignatures.contains(contentSignature)) {
        // Same content under a new locator: the old book may just have lost
        // its source (SAF grant reclaimed, file moved).
        final candidates = knownBooks[contentSignature];
        if (candidates != null) {
          final relinked = await BookImportFingerprint.relinkIfStale(
            db,
            candidates: candidates,
            newSourceType: importSource.sourceType,
            newSourceLocator: importSource.sourceLocator,
            newStorageType: importSource.storageType,
          );
          if (relinked != null) {
            debugPrint('Relinked book source');
            knownLocators.add(normalizedSourceLocator);
            candidates[candidates.indexOf(relinked)] = BookSourceRef(
              bookId: relinked.bookId,
              sourceType: importSource.sourceType,
              sourceLocator: importSource.sourceLocator,
            );
            return ImportOutcome.relinked;
          }
        }
        debugPrint('Skipping duplicate import');
        return ImportOutcome.skipped;
      }

      // EPUB filenames are often scraped junk ("[Author] Title (Z-Lib)"); the
      // OPF has the real title/author. Only read it for non-duplicates, and
      // fall back to the filename on any failure.
      ({Uint8List? jpeg})? cover;
      final meta = path.extension(fileName).toLowerCase() == '.epub'
          ? await readEpubMetadataForImport(
              sourceType: importSource.sourceType,
              sourceLocator: importSource.sourceLocator,
              transientFilePath: transientFilePath,
              onCover: (jpeg) => cover = (jpeg: jpeg),
            )
          : null;
      final resolved = resolveImportedTitleAuthor(fileName, meta);
      final title = resolved.title;

      final book = Book(
        id: const Uuid().v4(),
        title: title,
        author: resolved.author,
        sourceLocator: importSource.sourceLocator,
        sourceType: importSource.sourceType,
        format: path.extension(fileName).replaceAll('.', '').toLowerCase(),
        titleSortKey: buildTitleSortKey(title),
        isPrivate: isPrivate,
        addedAt: addedAt,
        contentSignature: contentSignature,
        storageType: importSource.storageType,
      );

      await db.insertBook(book.toMap());
      if (cover case (:final jpeg)) {
        await OwnBookCovers.remember(book.id, jpeg);
      }
      knownLocators.add(normalizedSourceLocator);
      if (contentSignature != null) {
        knownSignatures.add(contentSignature);
        knownBooks.putIfAbsent(contentSignature, () => []).add(
              BookSourceRef(
                bookId: book.id,
                sourceType: importSource.sourceType,
                sourceLocator: importSource.sourceLocator,
              ),
            );
      }
      return ImportOutcome.imported;
    } catch (e) {
      debugPrint('Error importing a book: ${e.runtimeType}');
      return ImportOutcome.failed;
    }
  }

  /// Library-folder import (docs/DESIGN_LIBRARY_FOLDERS.md Phase B):
  /// one tree grant covers the whole folder, every book inside is imported
  /// by reference (sourceType androidTreeUri, NO per-file persisted grant).
  Future<void> _importLibraryFolder(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;

    final Map<String, dynamic>? picked;
    try {
      picked = await BookSourcePlatform.pickLibraryFolder();
    } catch (e) {
      debugPrint('Library folder pick failed: ${e.runtimeType}');
      if (context.mounted) {
        _toast(context, loc.importFailed,
            tone: NyanSnackTone.error);
      }
      return;
    }
    if (picked == null) return; // user cancelled
    final treeUri = picked['uri'] as String?;
    if (treeUri == null || treeUri.isEmpty) return;
    if (!context.mounted) return;
    await _importFromTrees(context, [treeUri]);
  }

  /// Imports every book under [treeUris] that is not on a shelf yet.
  Future<void> _importFromTrees(
    BuildContext context,
    List<String> treeUris, {
    bool isRescan = false,
  }) async {
    final loc = AppLocalizations.of(context)!;

    // Cancel stops before the next book; the one in flight finishes, and
    // everything imported so far stays. Available from the first toast so a
    // slow folder scan can be stopped too.
    var cancelled = false;
    final isPrivate =
        ref.read(featureManagerRpProvider).isPrivateShelfUnlocked &&
            _tabController.index == 1;
    void showLoading(String title, String? description) {
      if (!context.mounted) return;
      _toast(
        context,
        title,
        description: description,
        tone: NyanSnackTone.loading,
        actionLabel: cancelled ? null : loc.cancel,
        onActionTap: cancelled
            ? null
            : () {
                cancelled = true;
                showLoading(title, description);
              },
      );
    }

    DateTime? loadingShownAt;
    try {
      showLoading(loc.importingBooksTitle, loc.importingBooksSubtitle);
      loadingShownAt = DateTime.now();
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted) return;

      Future<void> finishCancelled() async {
        await _awaitMinLoadingDisplay(loadingShownAt);
        if (!context.mounted) return;
        _toast(context, loc.importCancelled,
            tone: NyanSnackTone.skipped);
      }

      final docs = <Map<Object?, Object?>>[];
      var truncated = false;
      var unreadable = 0;
      for (final treeUri in treeUris) {
        if (cancelled) return finishCancelled();
        try {
          final scan = await BookSourcePlatform.listTreeDocuments(treeUri);
          docs.addAll(((scan['documents'] as List?) ?? const [])
              .whereType<Map<Object?, Object?>>());
          truncated |= scan['truncated'] == true;
        } catch (e) {
          // One folder that is gone must not stop the others.
          debugPrint('Library folder scan failed: ${e.runtimeType}');
          unreadable++;
        }
      }

      if (unreadable == treeUris.length) {
        await _awaitMinLoadingDisplay(loadingShownAt);
        if (!context.mounted) return;
        _toast(context, loc.libraryFolderUnreadable,
            tone: NyanSnackTone.error);
        return;
      }
      if (docs.isEmpty) {
        await _awaitMinLoadingDisplay(loadingShownAt);
        if (!context.mounted) return;
        _toast(context, loc.libraryFolderEmpty,
            tone: NyanSnackTone.skipped);
        return;
      }
      if (cancelled) return finishCancelled();

      final db = ref.read(databaseServiceRpProvider);
      final existingIndex = await BookImportFingerprint.buildExistingIndex(db);
      if (cancelled) return finishCancelled();

      final knownSignatures = <String>{...existingIndex.signatures};
      final knownLocators = <String>{...existingIndex.normalizedLocators};
      final knownBooks = copyBooksBySignature(existingIndex.booksBySignature);

      // ponytail: fingerprinting uses a native sampled read (full read only
      // for providers without random access), but EPUB metadata still copies
      // a temp file per book. Revisit if big EPUB libraries import slowly.
      final result = await importFolderDocs(
        docs,
        isCancelled: () => cancelled,
        // Private shelf: no file names on screen outside the privacy overlay.
        onProgress: (current, name) => showLoading(
          loc.importingBooksProgress(current, docs.length),
          isPrivate ? null : name,
        ),
        importOne: (uri, name) => _importResolvedSource(
          db: db,
          importSource: _ImportedBookSource(
            sourceLocator: uri,
            sourceType: BookSourceType.androidTreeUri,
            displayName: name,
            signatureHint: name,
          ),
          knownLocators: knownLocators,
          knownSignatures: knownSignatures,
          knownBooks: knownBooks,
          isPrivate: isPrivate,
        ),
      );
      if (!context.mounted) return;
      await _awaitMinLoadingDisplay(loadingShownAt);
      if (!context.mounted) return;
      _showImportResult(result,
          isPrivate: isPrivate,
          truncated: truncated,
          folderMissing: unreadable > 0,
          isRescan: isRescan);
    } catch (e) {
      debugPrint('Import failed: ${e.runtimeType}');
      if (context.mounted && loadingShownAt != null) {
        await _awaitMinLoadingDisplay(loadingShownAt);
      }
      if (context.mounted) {
        _toast(
          context,
          loc.importFailed,
          tone: NyanSnackTone.error,
        );
      }
    }
  }

  Future<_ImportedBookSource?> _resolveImportedSource(PlatformFile file) async {
    final fileName = file.name;
    final identifier = file.identifier;
    final isAndroid = !kIsWeb && Platform.isAndroid;

    if (isAndroid &&
        identifier != null &&
        identifier.isNotEmpty &&
        identifier.startsWith('content://')) {
      final persisted =
          await BookSourcePlatform.persistReadPermission(identifier);
      if (!persisted) {
        debugPrint('Failed to persist read permission for imported content Uri');
        return null;
      }
      return _ImportedBookSource(
        sourceLocator: identifier,
        sourceType: BookSourceType.androidContentUri,
        displayName: fileName,
        signatureHint: fileName,
      );
    }

    final pickedPath = file.path;
    if (pickedPath != null && pickedPath.isNotEmpty) {
      // iOS/macOS: file_picker hands back a copy inside a *temporary*
      // directory that the OS (or our cache scavenger) may clear — the book
      // would silently die after import. Copy it into the app-owned library
      // so its lifetime is ours. Windows/Linux pickers return the user's
      // real path, which we reference in place.
      if (BookSandboxCopier.platformNeedsPrivateCopy) {
        try {
          final sandboxPath = await BookSandboxCopier.copyIntoLibrary(
            sourcePath: pickedPath,
            fileName: path.basename(pickedPath),
          );
          return _ImportedBookSource(
            sourceLocator: sandboxPath,
            sourceType: BookSourceType.filePath,
            displayName: path.basename(pickedPath),
            signatureHint: sandboxPath,
            storageType: BookStorageType.appPrivateCopy,
          );
        } catch (e) {
          // Fall back to the picked path: the import still succeeds, the
          // book just keeps the legacy at-risk lifetime.
          debugPrint('Sandbox copy failed, '
              'falling back to external path: ${e.runtimeType}');
        }
      }
      return _ImportedBookSource(
        sourceLocator: pickedPath,
        sourceType: BookSourceType.filePath,
        displayName: path.basename(pickedPath),
        signatureHint: pickedPath,
      );
    }

    debugPrint('Unable to resolve a stable import source');
    return null;
  }

  Future<void> _cleanupPickerTempFiles() async {
    final isAndroid = !kIsWeb && Platform.isAndroid;
    if (!isAndroid) return;

    try {
      await FilePicker.platform.clearTemporaryFiles();
    } catch (e) {
      debugPrint('Failed to clear file picker temporary files: ${e.runtimeType}');
    }
  }

  void _showImportMenu(BuildContext context) {
    final parentContext = context;
    final featureManager = ref.read(featureManagerRpProvider);
    final vm = _vm;
    final showPrivacyTab = featureManager.isPrivateShelfUnlocked;
    final isPrivateShelf = showPrivacyTab && _tabController.index == 1;
    final activeBooks = isPrivateShelf ? vm.privateBooks : vm.publicBooks;
    final loc = AppLocalizations.of(context)!;
    final shelfLabel = isPrivateShelf ? loc.privateShelf : loc.publicShelf;
    // Only the folders of the shelf in front: rescanning a private folder from
    // the public shelf would put its new books, and their names, in the open.
    final folders = libraryFoldersOf(activeBooks);

    showNyanSheet(
      context: context,
      builder: (context) {
        return ImportBookSheet(
          shelfLabel: shelfLabel,
          onImportFiles: () {
            Navigator.pop(context);
            _importBook(parentContext);
          },
          onImportFolder: (!kIsWeb && Platform.isAndroid)
              ? () {
                  Navigator.pop(context);
                  _importLibraryFolder(parentContext);
                }
              : null,
          folderCount: folders.length,
          onRescanFolders: folders.isEmpty
              ? null
              : () {
                  Navigator.pop(context);
                  _importFromTrees(parentContext, folders, isRescan: true);
                },
        );
      },
    );
  }

  void _showSortMenu(BuildContext context) async {
    // Two-axis sort sheet (key chips + Ascending/Descending segmented control)
    // that applies live while open, per `BookshelfScreen.jsx`.
    await showBookshelfSortSheet(
      context: context,
      currentSortBy: _prefs.sortBy,
      currentAscending: _prefs.isAscending,
      onChanged: (sortBy, isAscending) async {
        await _prefs.setSort(sortBy, isAscending);
        _vm.loadBooks();
      },
    );
  }

  Future<void> _handlePrivacyLock(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    final fm = ref.read(featureManagerRpProvider);
    final privacyService = ref.read(privacyLockServiceRpProvider);

    if (fm.isPrivateShelfUnlocked) {
      // Lock it
      fm.lockPrivateShelf();
      _toast(context, loc.privacyShelfLocked);
      // Force switch back to public tab if we were on private
      _tabController.animateTo(0);
    } else {
      // Unlock flow
      final hasPass = await privacyService.hasPassword();
      if (!mounted || !widget.appContext.mounted) return;

      if (!hasPass) {
        await _showSetPasswordDialog(widget.appContext);
      } else {
        await _showEnterPasswordDialog(widget.appContext);
      }
    }
  }

  void _unlockPrivateShelfAfterRouteSettles() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(featureManagerRpProvider).unlockPrivateShelf();
    });
  }

  Future<void> _showSetPasswordDialog(BuildContext context) async {
    // Full-screen PIN takeover (U16) — set→confirm. PrivacyLockService stores a
    // 4-digit hashed PIN, so the numeric keypad is the canonical entry surface.
    final created =
        await ref.read(privacyLockServiceRpProvider).showPinSetupGuarded(context);
    if (created == true && mounted) {
      _unlockPrivateShelfAfterRouteSettles();
    }
  }

  Future<void> _showEnterPasswordDialog(BuildContext context) async {
    final unlocked =
        await ref.read(privacyLockServiceRpProvider).showPinVerify(context);
    if (unlocked == true && mounted) {
      _unlockPrivateShelfAfterRouteSettles();
    }
  }

  // ── Toolbar ────────────────────────────────────────────────────────────────

  /// Settings on the left; search, order, view and lock on the right.
  Widget _buildToolbar(
      BuildContext context, FeatureManager featureManager, bool isPrivate) {
    final loc = AppLocalizations.of(context)!;
    final isGrid = _prefs.viewMode == ViewMode.grid;
    final unlocked = featureManager.isPrivateShelfUnlocked;
    return Row(
      children: [
        NyanSquareActionButton(
          icon: NyanIcons.settings,
          tooltip: loc.settingsTitle,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsPage()),
          ).then((_) => setState(() {})),
        ),
        const Spacer(),
        NyanSquareActionButton(
          icon: NyanIcons.search,
          tooltip: loc.selectionSearch,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BookSearchPage(isPrivate: isPrivate),
            ),
          ),
        ),
        NyanSquareActionButton(
          icon: NyanIcons.sort,
          tooltip: loc.sortBy,
          isActive: _prefs.sortBy != SortBy.recency || _prefs.isAscending,
          onPressed: () => _showSortMenu(context),
        ),
        NyanSquareActionButton(
          icon: isGrid ? NyanIcons.viewRows : NyanIcons.viewGrid,
          tooltip: isGrid ? loc.listView : loc.gridView,
          onPressed: () async {
            await _prefs.setViewMode(isGrid ? ViewMode.list : ViewMode.grid);
            if (mounted) setState(() {});
          },
        ),
        NyanSquareActionButton(
          icon: unlocked ? NyanIcons.lockOpen : NyanIcons.lock,
          tooltip: unlocked ? loc.lockPrivacyShelf : loc.unlockPrivacyShelf,
          onPressed: () => _handlePrivacyLock(context),
        ),
      ],
    );
  }

  /// Takes the place of the toolbar, at the same height, so nothing moves when
  /// multi-select starts.
  Widget _buildSelectionToolbar(
      BuildContext context, bool isPrivate, List<Book> books) {
    final loc = AppLocalizations.of(context)!;
    final nyan = context.nyanTheme;
    final allSelected =
        books.isNotEmpty && books.every((b) => _vm.isBookSelected(b.id));
    return Row(
      children: [
        NyanSquareActionButton(
          icon: NyanIcons.close,
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => _vm.toggleSelectionMode(active: false),
        ),
        const SizedBox(width: NyanSpacing.space4),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              loc.booksSelected(_vm.selectedCount),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: NyanTypography.uiFontFamily,
                fontSize: NyanTypography.body,
                fontWeight: FontWeight.w600,
                color: nyan.textPrimary,
              ),
            ),
          ),
        ),
        TextButton.icon(
          onPressed: () => _vm.selectAll(isPrivate),
          style: TextButton.styleFrom(
            foregroundColor: nyan.primary,
            minimumSize: const Size(0, NyanSpacing.minTapTarget),
            padding: const EdgeInsets.symmetric(horizontal: NyanSpacing.space8),
            textStyle: const TextStyle(
              fontFamily: NyanTypography.uiFontFamily,
              fontSize: NyanTypography.label,
              fontWeight: FontWeight.w500,
            ),
          ),
          icon: Icon(allSelected ? NyanIcons.deselect : NyanIcons.listChecks,
              size: 20),
          label: Text(allSelected ? loc.deselectAll : loc.selectAll),
        ),
      ],
    );
  }

  Widget _buildShelfSwitch(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return SegmentedTabControl(
      tabs: [
        SegmentedTab(label: loc.publicShelf),
        SegmentedTab(label: loc.privateShelf),
      ],
      selectedIndex: _tabController.index,
      onTabChanged: (index) {
        // The picked books belong to the shelf in front.
        if (_vm.isSelectionMode) return;
        _tabController.animateTo(index);
        setState(() {});
      },
    );
  }

  // ── Filters and the book being read ────────────────────────────────────────

  /// Hundreds of freshly imported books live under "Unread" instead of burying
  /// the few being read. Out of use during multi-select: a filter would hide
  /// picked books from view, and deleting them would be a trap.
  Widget _buildFilters(BuildContext context, bool isPrivate) {
    final loc = AppLocalizations.of(context)!;
    final locked = _vm.isSelectionMode;
    final current = _vm.statusFilterFor(isPrivate: isPrivate);
    final tags = _vm.tagsFor(isPrivate: isPrivate);
    final currentTag = _vm.tagFilterFor(isPrivate: isPrivate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: NyanSpacing.space8,
          children: [
            for (final (filter, label) in [
              (ShelfStatusFilter.all, loc.shelfFilterAll),
              (ShelfStatusFilter.reading, loc.shelfFilterReading),
              (ShelfStatusFilter.unread, loc.shelfFilterUnread),
              (ShelfStatusFilter.finished, loc.shelfFilterFinished),
            ])
              Expanded(
                child: NyanPillButton(
                  label: label,
                  selected: current == filter,
                  horizontalPadding: NyanSpacing.space4,
                  shrinkLabel: true,
                  // Not waited for: the view model notifies at once, and
                  // storing the choice is best-effort.
                  onPressed: locked
                      ? null
                      : () => unawaited(_vm.setStatusFilter(
                          isPrivate: isPrivate, filter: filter)),
                ),
              ),
          ],
        ),
        if (tags.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: NyanSpacing.space8,
              children: [
                for (final tag in tags)
                  IntrinsicWidth(
                    child: NyanPillButton(
                      label: tag,
                      selected: currentTag == tag,
                      onPressed: locked
                          ? null
                          : () => _vm.toggleTagFilter(
                              isPrivate: isPrivate, tag: tag),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildReadingNow(Book book) {
    final locked = _vm.isSelectionMode;
    return NyanContinueReadingCard(
      book: book,
      chapter: _vm.chapterNameOf(book),
      collapsed: _isHeroCollapsed,
      onContinue: locked ? null : () => unawaited(_openReader(book)),
      onToggleCollapse: locked
          ? null
          : () {
              setState(() => _isHeroCollapsed = !_isHeroCollapsed);
              // Not waited for: the card has changed already.
              unawaited(_prefs.setHeroCollapsed(_isHeroCollapsed));
            },
    );
  }

  // ── Page ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final vm = ref.watch(bookshelfViewModelRpProvider);
    final featureManager = ref.read(featureManagerRpProvider);
    return ListenableBuilder(
      listenable: Listenable.merge([featureManager, vm]),
      builder: (context, _) {
        final loc = AppLocalizations.of(context)!;
        // Shows once unlocked — free-tier feature (2026-07).
        final showSwitch = featureManager.isPrivateShelfUnlocked;
        final isPrivate = showSwitch && _tabController.index == 1;
        final selecting = vm.isSelectionMode;

        return PopScope(
          // See [HomeScreen.mayLeave]; this is for the predictive back gesture.
          canPop: !selecting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) vm.toggleSelectionMode(active: false);
          },
          child: Scaffold(
            body: Stack(
              children: [
                // Covers must not slide under the three navigation buttons.
                SafeArea(
                  child: vm.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : vm.loadFailed
                          ? AnnotationsLoadError(
                              title: loc.failedToLoadShelf,
                              onRetry: vm.loadBooks,
                            )
                          : _buildShelf(context, featureManager,
                              showSwitch: showSwitch, isPrivate: isPrivate),
                ),
                if (selecting)
                  Positioned(
                    left: NyanSpacing.space12,
                    right: NyanSpacing.space12,
                    bottom: NyanSpacing.space12 +
                        MediaQuery.viewPaddingOf(context).bottom,
                    child: _buildActionBar(context, isPrivate),
                  ),
              ],
            ),
            floatingActionButton: selecting
                ? null
                : NyanFAB(
                    onPressed: () => _showImportMenu(context),
                    icon: NyanIcons.add,
                    tooltip: loc.importBooksTitle,
                  ),
          ),
        );
      },
    );
  }

  Widget _buildActionBar(BuildContext context, bool isPrivate) {
    final books = _vm.selectedBooks;
    final single = books.length == 1 ? books.first : null;
    return SelectActionBar(
      isPrivateShelf: isPrivate,
      allFinished: books.isNotEmpty && books.every((b) => b.isFinished),
      onTags: () => _editSelectedTags(context),
      onToggleFinished: () => _toggleFinished(context),
      onMove: () => _moveSelectedBooks(context, !isPrivate),
      onDelete: () => _deleteSelectedBooks(context),
      onDetails:
          single == null ? null : () => _openBookDetails(context, single),
    );
  }

  Widget _buildShelf(
    BuildContext context,
    FeatureManager featureManager, {
    required bool showSwitch,
    required bool isPrivate,
  }) {
    final books = isPrivate ? _vm.visiblePrivateBooks : _vm.visiblePublicBooks;
    final hasBooks =
        (isPrivate ? _vm.privateCount : _vm.publicCount) > 0;
    // From the unfiltered list: it is the book being read even while another
    // filter is on.
    final reading = _vm.continueReadingBookFor(isPrivate: isPrivate);

    return CustomScrollView(
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _PinnedHeaderDelegate(
            extent: _kToolbarExtent + (showSwitch ? _kSwitchExtent : 0),
            child: Column(
              children: [
                Padding(
                  // The icons, not their tap areas, line up with the covers.
                  padding: const EdgeInsets.fromLTRB(NyanSpacing.space4,
                      NyanSpacing.space8, NyanSpacing.space4, NyanSpacing.space4),
                  child: SizedBox(
                    height: NyanSpacing.minTapTarget,
                    child: _vm.isSelectionMode
                        ? _buildSelectionToolbar(context, isPrivate, books)
                        : _buildToolbar(context, featureManager, isPrivate),
                  ),
                ),
                if (showSwitch)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(NyanSpacing.space16, 0,
                        NyanSpacing.space16, NyanSpacing.space8),
                    child: _buildShelfSwitch(context),
                  ),
              ],
            ),
          ),
        ),
        if (hasBooks)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                NyanSpacing.space16, 0, NyanSpacing.space16, NyanSpacing.space8),
            sliver: SliverToBoxAdapter(child: _buildFilters(context, isPrivate)),
          ),
        if (reading != null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                NyanSpacing.space16, 0, NyanSpacing.space16, NyanSpacing.space8),
            sliver: SliverToBoxAdapter(child: _buildReadingNow(reading)),
          ),
        if (books.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: _kBottomClearance),
              child: _buildEmpty(context, isPrivate, hasBooks),
            ),
          )
        else
          ..._buildBooks(context, books, featureManager, isPrivate),
      ],
    );
  }

  Widget _buildEmpty(BuildContext context, bool isPrivate, bool hasBooks) {
    final loc = AppLocalizations.of(context)!;
    // A filter without matches is not an empty shelf: say so instead of asking
    // for a first import.
    if (hasBooks) {
      return NyanEmptyState(
        iconData: NyanIcons.books,
        title: loc.shelfFilterNoMatches,
      );
    }
    final dark = context.nyanTheme.brightness == Brightness.dark;
    return NyanEmptyState(
      // The cat of the splash screen, cut out of those very pictures.
      icon: Image.asset(
        dark
            ? 'assets/images/empty_shelf_dark.png'
            : 'assets/images/empty_shelf.png',
        width: 240,
        excludeFromSemantics: true,
      ),
      title: isPrivate ? loc.emptyShelfMessage : loc.emptyShelfTitle,
      description: isPrivate ? loc.emptyPrivateShelf : loc.emptyShelfSubtitle,
    );
  }

  List<Widget> _buildBooks(
    BuildContext context,
    List<Book> books,
    FeatureManager featureManager,
    bool isPrivate,
  ) {
    final showInlineAd = !featureManager.forceProNudge &&
        !_adDismissed &&
        AdsUI.shouldShowBookshelfInlineAd(
          isPrivateShelf: isPrivate,
          isSelectionMode: false,
          isProUser: featureManager.isPro,
          bookCount: books.length,
        );
    final showProNudge = AdsUI.shouldShowProNudge(
      adsEnabled: featureManager.adsEnabled,
      isPrivateShelf: isPrivate,
      isSelectionMode: false,
      isProUser: featureManager.isPro,
      bookCount: books.length,
      forceProNudge: featureManager.forceProNudge,
    );

    final Widget bookSliver = _prefs.viewMode == ViewMode.grid
        ? SliverGrid.builder(
            gridDelegate: NyanBookGridCard.gridDelegate(context),
            itemCount: books.length,
            itemBuilder: (context, index) {
              final book = books[index];
              return NyanBookGridCard(
                book: book,
                isSelected: _vm.isBookSelected(book.id),
                isSelectionMode: _vm.isSelectionMode,
                isSourceMissing: _vm.isSourceMissing(book),
                missingLabel: AppLocalizations.of(context)!.fileNotFound,
                onTap: () => _onBookTap(book),
                onLongPress: () => _onBookLongPress(book),
              );
            },
          )
        : DecoratedSliver(
            decoration: bookListDecoration(context),
            sliver: SliverList.builder(
              itemCount: books.length,
              itemBuilder: (context, index) {
                final book = books[index];
                return BookListRow(
                  book: book,
                  isSelected: _vm.isBookSelected(book.id),
                  isSelectionMode: _vm.isSelectionMode,
                  isSourceMissing: _vm.isSourceMissing(book),
                  showDivider: index > 0,
                  onTap: () => _onBookTap(book),
                  onLongPress: () => _onBookLongPress(book),
                );
              },
            ),
          );

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
            NyanSpacing.space16, NyanSpacing.space8, NyanSpacing.space16, 0),
        sliver: bookSliver,
      ),
      if (showInlineAd || showProNudge)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              NyanSpacing.space16, NyanSpacing.space16, NyanSpacing.space16, 0),
          sliver: SliverToBoxAdapter(
            child: showInlineAd
                ? AdsUI.buildBookshelfInlineAd(context,
                    onDismiss: () => setState(() => _adDismissed = true))
                : AdsUI.buildProNudge(context),
          ),
        ),
      // The same with and without multi-select: a list at its end would jump.
      SliverToBoxAdapter(
        child: SizedBox(
          height: _kBottomClearance + NyanSpacing.space16,
        ),
      ),
    ];
  }

  void _onBookTap(Book book) {
    if (_vm.isSelectionMode) {
      _vm.toggleBookSelection(book.id);
    } else {
      // Not waited for: completes when the reader closes.
      unawaited(_openReader(book));
    }
  }

  void _onBookLongPress(Book book) {
    if (_vm.isSelectionMode) {
      _vm.toggleBookSelection(book.id);
    } else {
      _vm.toggleSelectionMode(active: true, initialBookId: book.id);
    }
  }

  /// Opens [book], then refreshes the shelf. Coming back from the last pages
  /// asks once whether it is finished; the status never changes by itself
  /// because progress is an estimate.
  Future<void> _openReader(Book book) async {
    await context.push('/reader/${book.id}');
    await _vm.loadBooks();
    if (!mounted || !BookshelfViewModel.reachedEnd(book, _vm.bookById(book.id))) {
      return;
    }
    final loc = AppLocalizations.of(context)!;
    final finished = await showNyanConfirmDialog(
      context,
      icon: NyanIcons.checkCircle,
      title: loc.finishedPromptTitle,
      description: loc.finishedPromptBody(book.title),
      confirmLabel: loc.markFinished,
      cancelLabel: loc.finishedPromptLater,
    );
    if (finished == true) {
      await _runShelfEdit(() => _vm.setFinished([book], true));
    }
  }

  void _openBookDetails(BuildContext context, Book book) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookDetailsPage(book: book, bookData: book.toMap()),
      ),
    ).then((_) => _vm.loadBooks());
  }
}

const double _kToolbarExtent =
    NyanSpacing.space8 + NyanSpacing.minTapTarget + NyanSpacing.space4;
const double _kSwitchExtent = NyanSpacing.minTapTarget + NyanSpacing.space8;

/// Height of what floats at the bottom of the shelf: the add button, or the
/// action bar of multi-select.
const double _kBottomClearance = 80;

/// A toast that stays clear of the controls at the bottom.
void _toast(
  BuildContext context,
  String message, {
  String? description,
  String? actionLabel,
  VoidCallback? onActionTap,
  NyanSnackTone tone = NyanSnackTone.info,
}) =>
    SnackBarUtils.show(
      context,
      message,
      description: description,
      actionLabel: actionLabel,
      onActionTap: onActionTap,
      tone: tone,
      bottomClearance: _kBottomClearance,
    );

/// Toolbar and shelf switch; a line parts them from books scrolled below.
class _PinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedHeaderDelegate({required this.extent, required this.child});

  final double extent;
  final Widget child;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    final nyan = context.nyanTheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: nyan.background),
      position: DecorationPosition.background,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: overlapsContent
              ? Border(bottom: BorderSide(color: nyan.floatingEdge))
              : null,
        ),
        child: SizedBox(
          height: extent,
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_PinnedHeaderDelegate oldDelegate) => true;
}

// ── Imported book source ───────────────────────────────────────────────────────

class _ImportedBookSource {
  final String sourceLocator;
  final String sourceType;
  final String displayName;
  final String signatureHint;
  final String storageType;

  const _ImportedBookSource({
    required this.sourceLocator,
    required this.sourceType,
    required this.displayName,
    required this.signatureHint,
    this.storageType = BookStorageType.externalPath,
  });
}
