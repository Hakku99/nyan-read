import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:pdfx/pdfx.dart';

import '../../../../core/models/book.dart';
import '../../../../core/models/highlight.dart';
import '../../../../core/services/reader_preferences_service.dart';
import '../../../../core/theme/theme_presets.dart';
import '../../../../core/utils/book_source_access.dart';
import '../../../../l10n/app_localizations.dart';
import '../reader_engine.dart';
import '../page_turn_request.dart';
import '../page_presentation.dart';
import '../text_search.dart';
import 'pdf_page_overlay.dart';
import 'pdf_position.dart';
import 'pdf_text_source.dart';
import 'pdfium_document.dart';

/// Log/report-safe summary of a PDF open failure: type and platform code only.
/// Platform and file-system messages can embed the source path (§2.2.4).
String describePdfOpenError(Object error) => error is PlatformException
    ? 'PlatformException(${error.code})'
    : error.runtimeType.toString();

class PdfReaderEngine
    implements
        ReaderEngine,
        TextReaderCapability,
        TextSearchCapability,
        PageMetricsCapability,
        PositionVisibilityCapability,
        ProgressLookupCapability,
        PagePresentationCapability {
  final _presentations = <int, ImageProvider>{};
  static const ReaderCapabilities _capabilities = ReaderCapabilities(
    typography: CapabilityLevel.none,
    // Dark canvases invert the page; light ones leave it as printed.
    theme: CapabilityLevel.limited,
    // Needs a text layer: a scanned page has none.
    highlights: CapabilityLevel.limited,
    annotations: CapabilityLevel.limited,
    pageAnimation: CapabilityLevel.none,
    chapterNavigation: ReaderChapterNavigation.synthetic,
  );

  final Book book;
  late PdfController _pdfController;
  bool _isInit = false;
  bool _disposed = false;
  String? _temporaryPdfPath;
  // PdfController does not own native document closure. Keep a successful
  // settlement signal so cleanup never re-awaits an already reported open error.
  Future<void>? _documentLoadComplete;
  PdfDocument? _document;
  final Set<Future<void>> _pageWork = {};
  // Tracks whether the underlying PdfDocument future has resolved; used to
  // gate [getProgress] / [getCurrentPosition] so we don't hit the controller
  // before it has real page numbers.
  bool _isDocumentReady = false;
  bool _isViewportReady = false;
  bool _initialRestoreResolved = false;
  bool _initialPageConfirmed = false;
  int? _initialNavigationTarget;
  int? _pendingPage;
  double? _pendingProgress;
  int _pendingPageOffset = 0;
  Completer<void>? _pendingNavigation;
  Object? _documentError;
  ReaderConfig _config = const ReaderConfig(
    backgroundColor: Colors.white,
    textColor: Colors.black,
    fontSize: 18,
    lineHeight: 1.5,
  );

  PdfReaderEngine(
    this.book, {
    PdfTextOpener openText = openPdfTextSource,
    PdfiumOpener openPdfium = openPdfiumDocument,
  })  : _openText = openText,
        _openPdfium = openPdfium;

  final PdfTextOpener _openText;
  final PdfiumOpener _openPdfium;

  /// Set once [unlock] succeeded; the next [initialize] shows it.
  PdfiumDocument? _unlocked;
  String? _sourcePath;

  /// Opens after the pages do; null without one (or before the document).
  Future<PdfTextSource?>? _textSource;

  /// Text of every page read so far; character boxes only of the last few.
  final _pageTexts = <int, String>{};
  final _pages = <int, PdfTextPage>{};
  static const _keptPages = 6;

  final _highlights = ValueNotifier<List<Highlight>>(const []);
  ReaderTextHighlightCallback? _onTextHighlighted;
  ReaderHighlightTapCallback? _onHighlightTapped;

  @override
  void configureInteractions({
    ReaderTextHighlightCallback? onTextHighlighted,
    ReaderHighlightTapCallback? onHighlightTapped,
    ReaderContentTapCallback? onContentTap,
    ReaderLinkTapCallback? onLinkTapped,
  }) {
    // Taps on the page itself reach the reader through its own detector.
    _onTextHighlighted = onTextHighlighted;
    _onHighlightTapped = onHighlightTapped;
  }

  @override
  void setHighlights(List<Highlight> highlights) {
    if (!_disposed) _highlights.value = List.unmodifiable(highlights);
  }

  /// Text of a page (zero-based) that has been read already, else null: the
  /// contract is synchronous and reading a page is not.
  @override
  String? getParagraphText(int paragraphIndex) => _pageTexts[paragraphIndex];

  Future<PdfTextSource?> _openTextSource() async {
    final document = _document;
    if (document is PdfiumDocument) return document.text;
    try {
      return await _openText(_sourcePath!);
    } catch (error) {
      // Pages still show; only outline, search and selection are missing.
      debugPrint('PDF text layer unavailable (${error.runtimeType}).');
      return null;
    }
  }

  Future<PdfTextPage?> _loadPageText(int index) async {
    final known = _pages.remove(index);
    if (known != null) return _pages[index] = known;
    try {
      final page = await (await _textSource)?.page(index);
      if (page == null || _disposed) return null;
      _pageTexts[index] = page.text;
      _pages[index] = page;
      if (_pages.length > _keptPages) _pages.remove(_pages.keys.first);
      return page;
    } catch (error) {
      debugPrint('PDF page text unavailable (${error.runtimeType}).');
      return null;
    }
  }

  @override
  Stream<List<ReaderSearchHit>> search(String query) async* {
    final pattern = searchPattern(query, acrossLines: true);
    if (pattern == null) return;
    var left = kMaxSearchHits;
    for (var i = 0; i < getPageCount() && left > 0; i++) {
      final text = _pageTexts[i] ?? (await _loadPageText(i))?.text;
      if (_disposed) return;
      final hits = text == null
          ? const <ReaderSearchHit>[]
          : findInText(text, pattern, i, isPage: true)
              .take(left)
              .toList(growable: false);
      left -= hits.length;
      // Also when empty: a cancelled search only stops at a yield.
      yield hits;
    }
  }

  /// White paper becomes [background] and black ink [ink], keeping hues: a
  /// plain inversion would turn red into cyan. Null on light canvases.
  static ColorFilter? _nightFilter(Color background, Color ink) {
    if (background.computeLuminance() >= 0.5) return null;
    // CSS `invert(1) hue-rotate(180deg)`; each row sums to 1.
    const rows = [
      [-0.574, 1.430, 0.144],
      [0.426, 0.430, 0.144],
      [0.426, 1.430, -0.856],
    ];
    final from = [background.r, background.g, background.b];
    final to = [ink.r, ink.g, ink.b];
    return ColorFilter.matrix([
      for (var i = 0; i < 3; i++) ...[
        for (final weight in rows[i]) (from[i] - to[i]) * weight,
        0,
        to[i] * 255,
      ],
      0, 0, 0, 1, 0, //
    ]);
  }

  Widget _decoratePage(
      BuildContext context, ImageProvider provider, Widget image) {
    if (provider is! PdfPageImageProvider) return image;
    final filter = _nightFilter(_config.backgroundColor, _config.textColor);
    return PdfPageOverlay(
      // pdfx names it pageNumber but passes the zero-based index.
      page: provider.pageNumber,
      loadText: _loadPageText,
      highlights: _highlights,
      // Keeps black ink black, or light ink light, under a mark.
      markBlendMode: filter == null ? BlendMode.multiply : BlendMode.screen,
      onTextHighlighted: (page, start, end, text, color) =>
          _onTextHighlighted?.call(page, start, end, text, color),
      onHighlightTapped: (highlight) => _onHighlightTapped?.call(highlight),
      child: filter == null
          ? image
          : ColorFiltered(colorFilter: filter, child: image),
    );
  }

  @override
  ReaderCapabilities get capabilities => _capabilities;

  // Keep the last confirmed page saveable after the viewport has detached.
  bool get canSaveReadingPosition => _initialPageConfirmed && !_disposed;

  /// The stored position has been read and any restore request has completed.
  void markInitialRestoreResolved() {
    _initialRestoreResolved = true;
    _confirmInitialPage();
  }

  void _confirmInitialPage() {
    if (_initialPageConfirmed ||
        !_initialRestoreResolved ||
        !_isViewportReady ||
        (_document?.pagesCount ?? 0) <= 0 ||
        _pendingNavigation != null) {
      return;
    }
    final target = _initialNavigationTarget;
    if (target == null || _pdfController.page == target) {
      _initialPageConfirmed = true;
      _initialNavigationTarget = null;
    }
  }

  /// Settles (never throws) once the open attempt finishes; check
  /// [documentError] afterwards. Lets the controller surface an open failure
  /// without [initialize] having to block on a multi-MB parse.
  Future<void>? get documentLoadComplete => _documentLoadComplete;

  /// The error of the latest open attempt, or null while opening / on success.
  Object? get documentError => _documentError;

  @override
  Future<void> initialize() async {
    if (_disposed) return;
    if (_isInit) {
      // Only a failed open may be re-run (reader error page "Retry").
      if (_documentError == null) return;
      _documentError = null;
      final documentFuture = _preparePdfDocument();
      // Reuse the mounted PdfView's controller: disposing it here would pull
      // the controller out from under the still-attached view. Setting
      // `document` also covers a view that attaches after this call.
      _pdfController.document = documentFuture;
      _trackDocument(documentFuture);
      unawaited(_pdfController.loadDocument(documentFuture));
      return;
    }

    // Phase 2 · P0-6: compose the whole "resolve source + open PDF" pipeline
    // into a single Future handed to PdfController so [initialize] itself
    // returns on the next microtask.  Previously this method awaited the
    // content-URI copy and opened the document synchronously, which held
    // the reader's load path (and the scaffold CircularProgressIndicator)
    // for the full duration of a multi-MB PDF parse on Android.
    final documentFuture = _preparePdfDocument();
    _pdfController = PdfController(document: documentFuture);
    _isInit = true;
    _trackDocument(documentFuture);
  }

  // The future is also consumed by PdfController internally, but we track
  // its resolution ourselves so that getProgress / getCurrentPosition /
  // getPageCount can bail out cleanly until the document is real.  The error
  // is exposed via [documentError] for ReaderController to show the shared
  // error page.
  void _trackDocument(Future<PdfDocument> documentFuture) {
    _documentLoadComplete = documentFuture.then<void>(
      (document) {
        _document = document;
        _isDocumentReady = !_disposed;
        if (!_disposed) _textSource = _openTextSource();
      },
      onError: (Object error, StackTrace stack) {
        debugPrint('PDF document open failed: ${describePdfOpenError(error)}');
        _documentError = error;
        _finishNavigation(error, stack);
      },
    );
  }

  /// Tries [password] on a document whose [documentError] is
  /// [PdfPasswordRequired]. True when it opened: [initialize] then shows it.
  Future<bool> unlock(String password) async {
    final path = _sourcePath;
    if (path == null || _disposed) return false;
    try {
      final document = await _openPdfium(path, password: password);
      if (document == null) return false;
      if (_disposed) {
        await document.close();
        return false;
      }
      _unlocked = document;
      return true;
    } on PdfPasswordRequired {
      return false;
    } catch (error) {
      debugPrint('PDF unlock failed (${error.runtimeType}).');
      return false;
    }
  }

  Future<PdfDocument> _preparePdfDocument() async {
    // Still reads the source prepared by the failed attempt: keep that file.
    final unlocked = _unlocked;
    if (unlocked != null) return unlocked;
    // A retry replaces the failed attempt's temporary copy; drop the old one.
    final previousTemp = _temporaryPdfPath;
    if (previousTemp != null) {
      _temporaryPdfPath = null;
      await _deleteTemporaryPdf(previousTemp);
    }
    final source = await BookSourceAccess.preparePdfCompatibleSource(book);
    _temporaryPdfPath = source.isTemporary ? source.path : null;
    _sourcePath = source.path;
    try {
      return await PdfDocument.openFile(source.path);
    } catch (error, stack) {
      // pdfx does not say why it failed. PDFium does, and opens some files
      // the system renderer refuses.
      PdfiumDocument? document;
      try {
        document = await _openPdfium(source.path);
      } on PdfPasswordRequired {
        rethrow;
      } catch (_) {
        // Broken for PDFium too: the first error is the one to report.
      }
      if (document == null) Error.throwWithStackTrace(error, stack);
      return document;
    }
  }

  @override
  void setConfig(ReaderConfig config) {
    _config = config;
  }

  @override
  double? getProgress() {
    if (!_isInit || !_isDocumentReady) return 0.0;
    final count = _pdfController.pagesCount;
    if (count == null || count == 0) return 0.0;
    return _pdfController.page / count;
  }

  @override
  Widget buildReader(BuildContext context) {
    if (!_isInit) {
      return _buildPlaceholder(context);
    }
    return _PdfReaderViewport(engine: this);
  }

  Widget _buildPdfView(VoidCallback onLoaded) {
    return PdfView(
      controller: _pdfController,
      onDocumentLoaded: (_) => onLoaded(),
      onPageChanged: (_) => _confirmInitialPage(),
      scrollDirection: Axis.vertical,
      // Phase 2 · P0-6: themed placeholder while the PdfDocument future
      // resolves.  pdfx 2.9.2 exposes placeholders via the `builders` slot;
      // we deliberately set [documentLoaderBuilder] (full-surface spinner)
      // AND [errorBuilder] (inline failure text) because the default builder
      // in pdfx relies on Material's default blue spinner, which ignores
      // the app theme.
      builders: PdfViewBuilders<DefaultBuilderOptions>(
        pageBuilder: _buildPage,
        options: const DefaultBuilderOptions(),
        documentLoaderBuilder: _buildPlaceholder,
        pageLoaderBuilder: _buildPlaceholder,
        errorBuilder: _buildErrorPlaceholder,
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    final nyan = resolveNyanTheme(Theme.of(context));
    return Center(
      child: SizedBox(
        width: 36,
        height: 36,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          valueColor: AlwaysStoppedAnimation<Color>(nyan.primary),
        ),
      ),
    );
  }

  PhotoViewGalleryPageOptions _buildPage(BuildContext context,
      Future<PdfPageImage> image, int index, PdfDocument document) {
    // pdfx completes this future after its finally block closes the page.
    // Observing only renderer completion would close the document too early.
    final work =
        image.then<void>((_) {}, onError: (Object error, StackTrace stack) {
      // The original image future still surfaces the error through PdfView.
      debugPrint('PDF page rendering failed (${error.runtimeType}).');
    });
    _pageWork.add(work);
    // Disposal must include every submitted page, including queued renders.
    unawaited(work.whenComplete(() => _pageWork.remove(work)));
    final provider = PdfPageImageProvider(image, index, document.id);
    _presentations[index] = provider;
    // Only nearby page handles are needed; never retain a second book cache.
    _presentations.removeWhere((key, _) => (key - index).abs() > 2);
    return PhotoViewGalleryPageOptions(
      imageProvider: provider,
      minScale: PhotoViewComputedScale.contained,
      maxScale: PhotoViewComputedScale.contained * 3.0,
      initialScale: PhotoViewComputedScale.contained,
      heroAttributes: PhotoViewHeroAttributes(tag: '${document.id}-$index'),
    );
  }

  @override
  Future<bool> waitForPagePresentation(PageTurnRequest request) async {
    await request.wait(WidgetsBinding.instance.endOfFrame);
    if (_disposed || !_isDocumentReady) return false;
    final page = _pdfController.page;
    final provider = _presentations[page - 1];
    if (provider == null || !await waitForImageFrame(provider, request)) {
      return false;
    }
    await request.wait(WidgetsBinding.instance.endOfFrame);
    return _isDocumentReady && _pdfController.page == page;
  }

  // Fallback only: ReaderController overlays ReaderErrorView on open failure,
  // so this stays hidden underneath and must not echo the raw platform error.
  Widget _buildErrorPlaceholder(BuildContext context, Exception error) {
    final nyan = resolveNyanTheme(Theme.of(context));
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          AppLocalizations.of(context)?.errorParseFailedBody ?? '',
          textAlign: TextAlign.center,
          style: TextStyle(color: nyan.textSecondary, fontSize: 13),
        ),
      ),
    );
  }

  @override
  Future<void> goToPosition(ReadingPosition position) async {
    // A highlight addresses its page as a paragraph.
    final index = position.paragraphIndex;
    final pageNumber = position.pageNumber ?? (index == null ? null : index + 1);
    if (pageNumber == null) return;
    await _navigate(page: pageNumber);
  }

  /// The exact inverse of [getProgress], page by page. [seekToProgress] spreads
  /// the pages over 0..1 instead, so page 1 of 12 (8%) would lead to page 2.
  @override
  ReadingPosition? positionForProgress(double progress) {
    final count = getPageCount();
    if (count <= 0 || !progress.isFinite) return null;
    return ReadingPosition(
        pageNumber: (progress * count).round().clamp(1, count));
  }

  @override
  Future<void> seekToProgress(double progress) async {
    if (!progress.isFinite) return;
    await _navigate(progress: progress.clamp(0.0, 1.0));
  }

  Future<void> _navigate({int? page, double? progress, int pageOffset = 0}) {
    if (_disposed || !_isInit) return Future<void>.value();
    final error = _documentError;
    if (error != null) return Future<void>.error(error);
    // A newer explicit navigation owns the target; an old restore must never
    // replay after it. Completion also releases callers waiting on disposal.
    _finishNavigation();
    _pendingPage = page;
    _pendingProgress = progress;
    _pendingPageOffset = pageOffset;
    final completion = Completer<void>();
    _pendingNavigation = completion;
    _applyNavigation();
    return completion.future;
  }

  void _finishNavigation([Object? error, StackTrace? stack]) {
    final completion = _pendingNavigation;
    _pendingNavigation = null;
    _pendingPage = null;
    _pendingProgress = null;
    _pendingPageOffset = 0;
    if (completion == null) return;
    if (error == null) {
      completion.complete();
    } else {
      completion.completeError(error, stack);
    }
  }

  Future<void> _stepPendingNavigation(int delta) {
    final progress = _pendingProgress;
    if (progress != null) {
      return _navigate(
        progress: progress,
        pageOffset: _pendingPageOffset + delta,
      );
    }
    return _navigate(page: (_pendingPage ?? _pdfController.page) + delta);
  }

  void _applyNavigation() {
    if (_disposed ||
        !_isDocumentReady ||
        !_isViewportReady ||
        _pendingNavigation == null) {
      return;
    }
    final count = _pdfController.pagesCount;
    if (count == null || count == 0) return;
    final page =
        (_pendingPage ?? ((_pendingProgress! * (count - 1)).round() + 1)) +
            _pendingPageOffset;
    final target = page.clamp(1, count);
    if (!_initialPageConfirmed) _initialNavigationTarget = target;
    try {
      _pdfController.jumpToPage(target);
      _finishNavigation();
      _confirmInitialPage();
    } catch (error, stack) {
      _finishNavigation(error, stack);
    }
  }

  @override
  bool isPositionVisible(ReadingPosition position) =>
      _isDocumentReady && position.pageNumber == _pdfController.page;

  @override
  ReadingPosition? getCurrentPosition() {
    if (!_isInit || !_isDocumentReady) return null;
    return PdfReadingPosition(pageNumber: _pdfController.page);
  }

  @override
  Future<void> goToChapter(ChapterLocator locator) async {
    if (locator.pageNumber != null) {
      await goToPosition(
        PdfReadingPosition(pageNumber: locator.pageNumber!),
      );
    }
  }

  @override
  Future<List<ReaderChapter>> getChapters() async {
    if (!_isInit || _disposed) return const [];

    try {
      // The document has a page count before pdfx attaches its viewport.
      await _documentLoadComplete;
      final count = _document?.pagesCount;
      if (_disposed || count == null || count <= 0) return const [];

      final outline = await _loadOutline();
      if (_disposed) return const [];
      if (outline.isNotEmpty) {
        return [
          for (final (i, entry) in outline.indexed)
            ReaderChapter(
              title: entry.title,
              index: i,
              locator: ChapterLocator(pageNumber: entry.page),
            ),
        ];
      }

      // No outline in the file: a mark every few pages still helps to move.
      final chapters = <ReaderChapter>[];
      const pagesPerChapter = 10;
      for (int i = 1; i <= count; i += pagesPerChapter) {
        chapters.add(
          ReaderChapter(
            // Empty on purpose: the engine has no l10n access; the UI renders
            // synthetic chapters via readerChapterTitle().
            title: '',
            index: chapters.length,
            locator: ChapterLocator(pageNumber: i),
            isSynthetic: true,
          ),
        );
      }

      return chapters;
    } catch (e) {
      debugPrint('Error extracting PDF chapters: ${e.runtimeType}');
      return const [];
    }
  }

  Future<List<PdfOutlineEntry>> _loadOutline() async {
    try {
      return await (await _textSource)?.outline() ?? const [];
    } catch (error) {
      debugPrint('PDF outline unavailable (${error.runtimeType}).');
      return const [];
    }
  }

  @override
  Future<void> nextPage() async {
    if (_disposed || !_isInit) return;
    if (!_isDocumentReady || !_isViewportReady) {
      await _stepPendingNavigation(1);
      return;
    }
    // Scroll positions keep animating under "reduce motion" on their own.
    if (_config.pageTurnMode == PageTurnMode.tap ||
        WidgetsBinding.instance.disableAnimations) {
      final pageCount = _pdfController.pagesCount;
      if (pageCount == null || pageCount == 0) return;
      final target = (_pdfController.page + 1).clamp(1, pageCount);
      _pdfController.jumpToPage(target);
      return;
    }
    await _pdfController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.ease,
    );
  }

  @override
  Future<void> previousPage() async {
    if (_disposed || !_isInit) return;
    if (!_isDocumentReady || !_isViewportReady) {
      await _stepPendingNavigation(-1);
      return;
    }
    // Scroll positions keep animating under "reduce motion" on their own.
    if (_config.pageTurnMode == PageTurnMode.tap ||
        WidgetsBinding.instance.disableAnimations) {
      final pageCount = _pdfController.pagesCount;
      if (pageCount == null || pageCount == 0) return;
      final target = (_pdfController.page - 1).clamp(1, pageCount);
      _pdfController.jumpToPage(target);
      return;
    }
    await _pdfController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.ease,
    );
  }

  @override
  int getPageCount() =>
      (_isInit && _isDocumentReady) ? (_pdfController.pagesCount ?? 0) : 0;

  @override
  int getCurrentPageIndex() =>
      (_isInit && _isDocumentReady) ? (_pdfController.page - 1) : 0;

  @override
  bool get hasBottomBar => false;

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _isDocumentReady = false;
    _isViewportReady = false;
    _finishNavigation();
    _presentations.clear();
    _pageTexts.clear();
    _pages.clear();
    if (_isInit) {
      _pdfController.dispose();
    }

    // ReaderEngine.dispose is synchronous; native work finishes independently
    // after the view detaches, without blocking the UI or delaying by a timer.
    unawaited(_closeDocumentAndSource());
  }

  Future<void> _closeDocumentAndSource() async {
    try {
      await _documentLoadComplete;
      while (_pageWork.isNotEmpty) {
        await Future.wait(_pageWork);
      }
      await (await _textSource)?.close();
      // _unlocked differs from _document only when the reader closed between
      // unlocking and showing it.
      for (final document in {_document, _unlocked}) {
        if (document != null && !document.isClosed) await document.close();
      }
    } catch (error, stack) {
      // The reader has exited; route cleanup failures to the application error
      // handler and retain the temporary source when native closure fails.
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'PDF reader',
        context: ErrorDescription('while closing a PDF document'),
      ));
      return;
    } finally {
      _documentLoadComplete = null;
      _document = null;
    }
    final tempPath = _temporaryPdfPath;
    if (tempPath != null) {
      await _deleteTemporaryPdf(tempPath);
      _temporaryPdfPath = null;
    }
  }

  Future<void> _deleteTemporaryPdf(String tempPath) async {
    try {
      final file = File(tempPath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: FlutterError(
            'Temporary PDF source deletion failed (${e.runtimeType}).'),
        stack: stack,
        library: 'PDF reader',
        context: ErrorDescription('while deleting a temporary PDF source'),
      ));
    }
  }
}

// pdfx reports document success before its PageView is attached. The viewport
// owns this frame boundary so a detached/replaced view cannot replay a restore.
class _PdfReaderViewport extends StatefulWidget {
  const _PdfReaderViewport({required this.engine});

  final PdfReaderEngine engine;

  @override
  State<_PdfReaderViewport> createState() => _PdfReaderViewportState();
}

class _PdfReaderViewportState extends State<_PdfReaderViewport> {
  @override
  void initState() {
    super.initState();
    _scheduleReady();
  }

  void _scheduleReady() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          widget.engine._disposed ||
          widget.engine._pdfController.loadingState.value !=
              PdfLoadingState.success) {
        return;
      }
      widget.engine._isViewportReady = true;
      widget.engine._applyNavigation();
      widget.engine._confirmInitialPage();
    });
  }

  @override
  Widget build(BuildContext context) =>
      PhotoViewImageScope(
        // A new closure every build: a changed canvas colour must reach the
        // pages, and this only builds when one did.
        wrap: (context, provider, image) =>
            widget.engine._decoratePage(context, provider, image),
        child: widget.engine._buildPdfView(_scheduleReady),
      );

  @override
  void dispose() {
    widget.engine._isViewportReady = false;
    super.dispose();
  }
}
