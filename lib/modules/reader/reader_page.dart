import 'package:flutter/services.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/book.dart';
import '../../core/models/highlight.dart';
import '../../core/services/reader_preferences_service.dart';
import '../../core/services/riverpod_providers.dart';
import '../../core/theme/nyan_radius.dart';
import '../../core/theme/nyan_shadows.dart';
import '../../core/theme/nyan_spacing.dart';
import '../../core/theme/nyan_typography.dart';
import '../../core/theme/theme_presets.dart';
import '../../core/ui/components/nyan_option_sheet.dart';
import '../../core/ui/components/nyan_secure_entry_dialog.dart';
import '../../core/ui/nyan_page_route.dart';
import '../../core/ui/nyan_theme_context.dart';
import '../bookmark/bookmark_list_page.dart';
import '../notes/notes_list_page.dart';
import 'reader_engine/reader_engine.dart';
import 'reader_engine/page_turn_request.dart';
import 'reader_engine/text_search.dart';
import 'controllers/content_meta_manager.dart';
import 'widgets/reader_search_page.dart';
import 'page_turn_input_gate.dart';
import 'reader_error.dart';
import 'reading_wake_lock.dart';
import 'widgets/reader_error_view.dart';
import 'widgets/highlight_note_dialog.dart';
import 'widgets/reader_link_actions.dart';
import 'widgets/reader_menu.dart';
import 'dart:async';
import '../../l10n/app_localizations.dart';
import 'widgets/reader_chapter_summary.dart';
import 'brightness/brightness_orchestrator.dart';
import 'brightness/brightness_repository.dart';
import 'brightness/system_brightness_adapter.dart';
import 'controllers/brightness_controller.dart';
import 'controllers/reader_controller.dart';
import 'controllers/reader_controller_provider.dart';
import 'brightness/overlay_widget.dart';
import 'widgets/chapter_list_widget.dart';
import 'widgets/one_paper_dock.dart';
import 'widgets/reader_brightness_popover.dart';
import 'widgets/reader_settings/reader_settings_text_panel.dart'
    show txtEncodingLabel;
import 'widgets/reader_system_bars.dart';
import 'widgets/smooth_page_reader.dart';
import 'widgets/reader_tap_zone.dart';
import 'widgets/reader_text_gestures.dart';
import '../../core/services/reading_reminder_service.dart';
import '../../core/ui/nyan_icons.dart';
import '../../core/utils/snackbar_utils.dart';
import 'widgets/rest_reminder_overlay.dart';
import '../settings/settings_page.dart';
import '../privacy/private_content_scope.dart';
export 'controllers/reader_controller.dart';

part 'reader_page_overlay.dart';
part 'reader_page_gesture_handler.dart';

/// Room the resting dock takes above the system bar.
const double _kDockClearance = 164;

/// The app theme, or its counterpart when [canvas] is of the other brightness.
ThemeData _canvasTheme(BuildContext context, Color canvas) {
  final app = Theme.of(context);
  final brightness =
      canvas.computeLuminance() < 0.5 ? Brightness.dark : Brightness.light;
  if (app.brightness == brightness) return app;
  return themePresets[brightness == Brightness.dark
          ? ThemePreset.sumiDark
          : ThemePreset.creamLight]!
      .themeData;
}

class ReaderPage extends ConsumerStatefulWidget {
  final String bookId;

  const ReaderPage({super.key, required this.bookId});

  @override
  ConsumerState<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends ConsumerState<ReaderPage>
    with WidgetsBindingObserver {
  late Future<Map<String, dynamic>?> _bookFuture;
  late final BrightnessController _brightnessController;
  ReaderController? _boundController;
  final GlobalKey<ScaffoldState> readerPageScaffoldKey =
      GlobalKey<ScaffoldState>();
  final GlobalKey _readerBodyKey = GlobalKey();
  final _textSelections = ReaderTextSelectionRegistry();
  bool _showControls = false;

  /// Guards the exit sequence (back key, top bar, private-shelf lock) so two
  /// triggers never save twice or pop two routes.
  bool _exiting = false;

  /// For the moment between dropping the book's controller and opening the
  /// book again with other settings (TXT encoding).
  bool _reopening = false;

  /// Resolved from the book row; drives FLAG_SECURE and lock-triggered exit.
  /// Starts true so the reader fails closed until the row says otherwise
  /// (also when the lookup fails).
  bool _isPrivateBook = true;

  /// One Paper: which sheet the dock has grown into (`chapters` / `settings`),
  /// or `null` when collapsed to a resting dock. `bookmarks` never sets this —
  /// it pushes a full destination page instead.
  DockAction? _openSheet;

  /// The sheet whose body is currently mounted. Lags [_openSheet] on close so
  /// the content stays visible through the collapse animation, then clears.
  DockAction? _displayedSheet;
  Timer? _sheetCloseTimer;

  /// Top-bar sun brightness popover. Mutually exclusive
  /// with [_openSheet].
  bool _brightnessPopoverOpen = false;
  Offset? _tapDownPosition;
  Offset? _panStartPosition;
  Offset? _panLastPosition;
  bool _isPanning = false;
  // Raised from 10 → 20 px: reduces false-positives from micro-jitter and
  // the first pixels of a text-selection drag.
  static const double _swipeThreshold = 20.0;
  // Minimum swipe velocity (px/s) OR delta (px) required to commit a page
  // turn from a pan gesture.  Slow drags that don't exceed either threshold
  // are suppressed so text-selection long-press-drags don't turn pages.
  static const double _swipeMinVelocity = 200.0;
  static const double _swipeMinDelta = 60.0;
  late final PageTurnRunner _pageTurns = PageTurnRunner(
    dispatch: (forward, request) {
      final controller = _boundController;
      if (controller == null) return Future<void>.value();
      return _dispatchPageTurn(controller, forward: forward, request: request);
    },
    canStart: () => mounted && !_exiting && !_textSelections.hasSelection,
    onFailure: (error) => _onPageTurnFailed(error),
  );
  Timer? _chapterSyncDebounce;
  bool _isChapterJumping = false;

  /// Where the reader was before the first drag of the progress bar, so that
  /// several drags in a row still lead back to the start. Forgotten once the
  /// controls close or the reader moves some other way.
  ReadingPosition? _seekOrigin;
  late final ReadingWakeLock _wakeLock;
  final GlobalKey<SmoothPageReaderState> _smoothPageReaderKey =
      GlobalKey<SmoothPageReaderState>();

  // ── Rest reminder ─────────────────────────────────────────────────────────
  late final ReadingReminderService _reminderService;
  Timer? _readingIntervalTimer;
  Timer? _countdownTimer;
  bool _showRestReminder = false;
  final ValueNotifier<int> _restSecondsRemaining = ValueNotifier(20);
  static const int _kRestCountdownSeconds = 20;

  @override
  void initState() {
    super.initState();
    final databaseService = ref.read(databaseServiceRpProvider);
    final readerPreferencesService = ref.read(readerPreferencesRpProvider);
    _wakeLock = ReadingWakeLock(readerPreferencesService)..poke();
    _bookFuture = databaseService.getBookById(widget.bookId);
    // Not awaited: initState is sync; this only refines _isPrivateBook once
    // the row is known, and failures keep the fail-closed default.
    unawaited(_bookFuture.then((row) {
      if (!mounted || row == null) return;
      final isPrivate = row['is_private'] == 1;
      if (isPrivate != _isPrivateBook) setState(() => _isPrivateBook = isPrivate);
    }).catchError((Object e) {
      debugPrint('Reader: could not resolve book privacy: $e');
    }));
    final brightnessRepository = BrightnessRepository(readerPreferencesService);
    final brightnessOrchestrator = BrightnessOrchestrator(
      repository: brightnessRepository,
      systemAdapter: SystemBrightnessAdapter(),
    );
    _brightnessController = BrightnessController(brightnessOrchestrator);
    unawaited(_brightnessController.initialize());
    // Left-edge drag reuses the same popover as the sun button — one UI for
    // brightness regardless of entry point.
    _brightnessController.isAdjusting
        .addListener(_onBrightnessAdjustingChanged);
    _reminderService = ref.read(readingReminderRpProvider);
    _reminderService.addListener(_onReminderSettingsChanged);
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
    _setupReadingTimer();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    _wakeLock.dispose();
    _pageTurns.dispose();
    _readingIntervalTimer?.cancel();
    _countdownTimer?.cancel();
    _restSecondsRemaining.dispose();
    _reminderService.removeListener(_onReminderSettingsChanged);
    WidgetsBinding.instance.removeObserver(this);
    _chapterSyncDebounce?.cancel();
    _sheetCloseTimer?.cancel();
    _boundController = null;
    _brightnessController.isAdjusting
        .removeListener(_onBrightnessAdjustingChanged);
    unawaited(_brightnessController.shutdown());
    _brightnessController.dispose();
    super.dispose();
  }

  void _onBrightnessAdjustingChanged() {
    if (!mounted) return;
    if (_brightnessController.isAdjusting.value) {
      if (_brightnessPopoverOpen) return;
      _dismissTextSelection();
      setState(() {
        _brightnessPopoverOpen = true;
        if (_openSheet != null) {
          _openSheet = null;
          _scheduleDisplayedSheetClear();
        }
      });
    } else {
      _closeBrightnessPopover();
    }
  }

  // ── Rest reminder logic ───────────────────────────────────────────────────

  void _setupReadingTimer() {
    _readingIntervalTimer?.cancel();
    if (!_reminderService.isEnabled || _showRestReminder) return;
    _readingIntervalTimer = Timer(
      Duration(minutes: _reminderService.intervalMinutes),
      _triggerRestReminder,
    );
  }

  void _onReminderSettingsChanged() => _setupReadingTimer();

  void _triggerRestReminder() {
    if (!mounted) return;
    _restSecondsRemaining.value = _kRestCountdownSeconds;
    setState(() => _showRestReminder = true);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      final next = _restSecondsRemaining.value - 1;
      if (next <= 0) {
        t.cancel();
        _finishRestReminder();
      } else {
        _restSecondsRemaining.value = next;
      }
    });
  }

  void _finishRestReminder() {
    if (!mounted) return;
    _countdownTimer?.cancel();
    setState(() => _showRestReminder = false);
    _setupReadingTimer();
  }

  @override
  void didChangePlatformBrightness() {
    // Under "match system" the app theme flips with the OS; the reading canvas
    // follows it unless the user picked a colour by hand.
    _boundController?.setAppBrightness(
        ref.read(themeManagerRpProvider).effectiveBrightness);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _pageTurns
        ..cancelQueue()
        ..cancelPresentation();
      _readingIntervalTimer?.cancel();
      _wakeLock.release();
    } else if (state == AppLifecycleState.resumed) {
      _wakeLock.poke();
      if (!_showRestReminder) _setupReadingTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Wrapper kept separate so the (large) reader tree below is untouched.
    return PrivateContentScope(
      isPrivate: _isPrivateBook,
      onLocked: _exitForLock,
      child: Listener(
        onPointerDown: (_) => _wakeLock.poke(),
        child: ReaderSystemBars(
          immersive: ref.read(readerPreferencesRpProvider).immersive,
          hidden: ref.read(readerPreferencesRpProvider).immersive &&
              !_showControls &&
              !_exiting &&
              // Pages, sheets and dialogs above the book bring the bars back.
              (ModalRoute.isCurrentOf(context) ?? true),
          child: ReaderFooterVisibility(
            visible: !_showControls,
            child: Builder(builder: _buildReader),
          ),
        ),
      ),
    );
  }

  /// Volume keys turn pages when the user asked for it. True swallows the key,
  /// so the volume stays as it is.
  bool _onKeyEvent(KeyEvent event) {
    final forward = event.logicalKey == LogicalKeyboardKey.audioVolumeDown;
    if (!forward && event.logicalKey != LogicalKeyboardKey.audioVolumeUp) {
      return false;
    }
    if (!mounted ||
        !ref.read(readerPreferencesRpProvider).volumeKeysTurnPages ||
        _exiting ||
        _openSheet != null ||
        _brightnessPopoverOpen ||
        _showRestReminder ||
        _boundController?.errorState != null ||
        !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return false;
    }
    // Holding the key down repeats it; one press is one page.
    if (event is KeyDownEvent && _boundController != null) {
      _wakeLock.poke();
      _setControlsVisible(false);
      _triggerPageTurn(forward: forward);
    }
    return true;
  }

  Future<void> _exitForLock() async {
    final controller = _boundController;
    if (controller == null) {
      // Still loading: nothing to save yet. Same re-entry/active-route guard
      // as _exitReader so a concurrent back press cannot cause a second pop.
      if (_exiting || !mounted) return;
      _exiting = true;
      if (ModalRoute.of(context)?.isActive ?? false) {
        Navigator.of(context).pop();
      }
      return;
    }
    await _exitReader(context, controller);
  }

  Future<void> _pickTxtEncoding(ReaderController controller) async {
    final preferences = ref.read(readerPreferencesRpProvider);
    final loc = AppLocalizations.of(context)!;
    final bookId = controller.book.id;
    final current = preferences.txtEncodingFor(bookId);
    final picked = await showNyanOptionSheet<TxtEncoding>(
      context: _canvasContext,
      title: loc.txtEncoding,
      subtitle: loc.txtEncodingHint,
      options: [
        for (final encoding in TxtEncoding.values)
          NyanOptionItem(
              value: encoding, label: txtEncodingLabel(encoding, loc)),
      ],
      currentValue: current,
    );
    if (picked == null || picked == current || !mounted || _exiting) return;
    _setControlsVisible(false);
    _pageTurns.cancelQueue();
    await _pageTurns.settled();
    try {
      await controller.saveBeforeExit();
    } catch (e) {
      debugPrint('Saving before reopening failed: ${e.runtimeType}');
    }
    await preferences.setTxtEncoding(bookId, picked);
    if (!mounted || _exiting) return;

    // Leave the old engine's widgets first, then let go of its controller:
    // the other way round they would outlive the state they listen to.
    _boundController = null;
    setState(() => _reopening = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    ref.invalidate(readerControllerRpProvider);
    setState(() => _reopening = false);
  }

  Future<void> _enterPdfPassword(ReaderController controller) async {
    final loc = AppLocalizations.of(context)!;
    final field = TextEditingController();
    await showNyanSecureEntryDialog(
      _canvasContext,
      title: loc.pdfPasswordTitle,
      description: loc.pdfPasswordBody,
      fields: [
        NyanSecureFieldConfig(
            label: loc.password, controller: field, autofocus: true),
      ],
      confirmLabel: loc.pdfPasswordEnter,
      cancelLabel: loc.cancel,
      onConfirm: (values) async => await controller.unlockPdf(values.single)
          ? null
          : loc.pdfPasswordWrong,
    );
    field.dispose();
  }

  /// The way out of an error the user can do something about.
  ({String label, IconData icon, VoidCallback onPressed})? _errorAction(
      ReaderController controller, ReaderErrorState error) {
    final loc = AppLocalizations.of(context)!;
    if (error.type == ReaderErrorType.passwordRequired) {
      return (
        label: loc.pdfPasswordEnter,
        icon: NyanIcons.lockOpen,
        onPressed: () => unawaited(_enterPdfPassword(controller)),
      );
    }
    // An undetected encoding is the one way a TXT fails to parse.
    if (error.type == ReaderErrorType.parseFailed &&
        controller.book.format == 'txt') {
      return (
        label: loc.txtEncoding,
        icon: NyanIcons.language,
        onPressed: () => unawaited(_pickTxtEncoding(controller)),
      );
    }
    return null;
  }

  Widget _buildReader(BuildContext context) {
    if (_reopening) return const Scaffold(body: SizedBox.shrink());
    return FutureBuilder<Map<String, dynamic>?>(
      future: _bookFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError || snapshot.data == null) {
          // Reuse the shared error page: localized, with a way back. A DB
          // failure is not "file missing", so it gets the generic error.
          if (snapshot.hasError) {
            debugPrint('[ReaderPage] Failed to load book row: ${snapshot.error}');
          }
          return Scaffold(
            body: ReaderErrorView(
              errorState: ReaderErrorState(
                type: snapshot.hasError
                    ? ReaderErrorType.unknown
                    : ReaderErrorType.fileNotFound,
              ),
              onBack: () => Navigator.pop(context),
            ),
          );
        }

        final book = Book.fromMap(snapshot.data!);

        final controllerArgs = ReaderControllerProviderArgs(
          book: book,
          brightnessController: _brightnessController,
        );
        final controller = ref.watch(
          readerControllerRpProvider(controllerArgs),
        );
        _boundController = controller;
        controller.engine.textCapability?.configureInteractions(
          onTextHighlighted: (paragraphIndex, start, end, text, colorCode) {
            final paragraphText = controller.engine.textCapability
                    ?.getParagraphText(paragraphIndex) ??
                '';
            unawaited(
              controller.addHighlight(
                paragraphIndex,
                start,
                end,
                text,
                colorCode,
                paragraphText,
              ),
            );
          },
          onHighlightTapped: (highlight) {
            if (!mounted) return;
            if (highlight.id == ContentMetaManager.foundMarkId) {
              controller.clearFound();
              return;
            }
            _showHighlightNoteDialog(_canvasContext, controller, highlight);
          },
          onContentTap: (globalPosition) {
            if (!mounted) return;
            _handleContentTap(context, globalPosition, controller);
          },
          onLinkTapped: (link) {
            if (!mounted) return;
            unawaited(followReaderLink(_canvasContext, controller, link));
          },
        );

        return Builder(
          builder: (context) {
            final readerPrefs = ref.watch(readerPreferencesRpProvider);
            final loc = AppLocalizations.of(context)!;
            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, result) async {
                if (didPop) return;
                // System back peels one layer at a time: a grown sheet or the
                // brightness popover closes first; only a resting dock exits.
                if (_openSheet != null) return _collapseSheet();
                if (_brightnessPopoverOpen) return _closeBrightnessPopover();
                await _exitReader(context, controller);
              },
              // Minimal subscription (P0-2, restored after the Riverpod
              // migration regressed it to a whole-page rebuild): this outer
              // subscription only re-evaluates Scaffold.backgroundColor.
              // The heavy Stack is passed via [child] — its widget instance
              // is identical across controller notifies, so the framework
              // skips rebuilding it. Layers that do track the controller
              // (reader body, chapter caption, error view, dock) each use a
              // scoped _ControllerSelect below.
              child: _ControllerSelect<Color>(
                listenable: controller,
                selector: () => controller.backgroundColor,
                child: BrightnessOverlayWidget(
                  stateListenable: _brightnessController.stateListenable,
                  warmthListenable: _brightnessController.warmthListenable,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // 1. Reader body + inline progress % label.
                      //    _ControllerSelect on a record so it only
                      //    rebuilds when (backgroundColor, hasBottomBar)
                      //    actually change — not on every chapter sync
                      //    or manager notify; the progress % label
                      //    subscribes to progressListenable on its own.
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (details) =>
                              _handleTapDown(context, details),
                          onTapUp: (details) => _handleTapUp(context, details),
                          onPanStart: (details) =>
                              _handlePanStart(context, details),
                          onPanUpdate: (details) =>
                              _handlePanUpdate(context, details),
                          onPanEnd: (details) =>
                              _handlePanEnd(context, details),
                          child: _ControllerSelect<(Color, bool)>(
                            listenable: controller,
                            selector: () => (
                              controller.backgroundColor,
                              controller.engine.hasBottomBar,
                            ),
                            builder: (context, slice, _) {
                              final (backgroundColor, hasBottomBar) = slice;
                              // Controller engine reference itself is
                              // stable; we only need it for
                              // buildReader() + the scroll callback.
                              // Read (not watch) to avoid adding
                              // another subscription.
                              final isDark =
                                  backgroundColor.computeLuminance() < 0.5;
                              final systemOverlayStyle = nyanSystemOverlayStyle(
                                isDark ? Brightness.dark : Brightness.light,
                              );

                              return AnnotatedRegion<SystemUiOverlayStyle>(
                                value: systemOverlayStyle,
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final padding =
                                        ReaderSystemBars.bodyInsetsOf(context);
                                    return Stack(
                                      children: [
                                        Padding(
                                          key: _readerBodyKey,
                                          padding: EdgeInsets.only(
                                            top: padding.top,
                                            bottom: padding.bottom,
                                          ),
                                          child: NotificationListener<
                                              ScrollNotification>(
                                            onNotification:
                                                (ScrollNotification _) {
                                              _scheduleDebouncedChapterSync(
                                                controller,
                                              );
                                              return false;
                                            },
                                            // RepaintBoundary isolates
                                            // the scrolling engine body
                                            // from the overlay layers
                                            // above it so a scroll
                                            // repaint does not dirty
                                            // the Scaffold.
                                            child: RepaintBoundary(
                                              // renderEpoch bumps when the
                                              // engine finishes initialize()
                                              // / chapter load — without this
                                              // gate, buildReader() only
                                              // reruns on an unrelated
                                              // setState (e.g. a user tap),
                                              // so the loading spinner would
                                              // hang until the next tap.
                                              child: _ControllerSelect<
                                                  (
                                                    int,
                                                    PageTurnMode,
                                                    Object,
                                                    Color,
                                                    Color
                                                  )>(
                                                listenable: controller,
                                                // Preferences is a service Provider,
                                                // not a reactive notifier Provider.
                                                // Observe only presentation inputs
                                                // through controller notifications.
                                                selector: () => (
                                                  controller.renderEpoch,
                                                  readerPrefs.pageTurnMode,
                                                  readerPrefs.textLayoutKey,
                                                  controller.backgroundColor,
                                                  controller.textColor,
                                                ),
                                                builder: (context, _, __) =>
                                                    SmoothPageReader(
                                                  pdfTapZones:
                                                      controller.book.format ==
                                                          'pdf',
                                                  snapshotIncoming:
                                                      controller.book.format !=
                                                          'pdf',
                                                  layoutIdentity: (
                                                    readerPrefs.textLayoutKey,
                                                    controller.backgroundColor,
                                                    controller.textColor,
                                                  ),
                                                  enabled: readerPrefs
                                                          .pageTurnMode ==
                                                      PageTurnMode.tap,
                                                  key: _smoothPageReaderKey,
                                                  onPreviousTap: () {
                                                    _triggerPageTurn(forward: false);
                                                  },
                                                  onNextTap: () {
                                                    _triggerPageTurn(forward: true);
                                                  },
                                                  onCenterTap: () {
                                                    _showReaderControls(
                                                      context,
                                                      controller,
                                                    );
                                                  },
                                                  child: ReaderTextGestures(
                                                    selections: _textSelections,
                                                    onCenterInteraction: () =>
                                                        _pageTurns
                                                            .cancelPresentation(),
                                                    isTurnZone: (position) {
                                                      final box =
                                                          _smoothPageReaderKey
                                                                  .currentContext
                                                                  ?.findRenderObject()
                                                              as RenderBox?;
                                                      if (box == null ||
                                                          !box.hasSize) {
                                                        return false;
                                                      }
                                                      final x = box
                                                          .globalToLocal(
                                                              position)
                                                          .dx;
                                                      return ReaderTapZone.at(x,
                                                              box.size.width) !=
                                                          ReaderTapZone.center;
                                                    },
                                                    horizontal: readerPrefs
                                                            .pageTurnMode ==
                                                        PageTurnMode.tap,
                                                    onStart: (details) =>
                                                        _handlePanStart(
                                                            context, details),
                                                    onUpdate: (details) =>
                                                        _handlePanUpdate(
                                                            context, details),
                                                    onEnd: (details) =>
                                                        _handlePanEnd(
                                                            context, details),
                                                    // Scroll mode only: a touch
                                                    // landing on the list mid-turn
                                                    // would stop animateTo halfway
                                                    // (audit N17). Absorbed taps and
                                                    // pans still reach the outer
                                                    // detector and queue a turn.
                                                    child: ValueListenableBuilder<
                                                        bool>(
                                                      valueListenable:
                                                          _pageTurns.busy,
                                                      child: controller.engine
                                                          .buildReader(context),
                                                      builder: (context,
                                                              busy, child) =>
                                                          AbsorbPointer(
                                                        absorbing: busy &&
                                                            readerPrefs
                                                                    .pageTurnMode ==
                                                                PageTurnMode
                                                                    .swipe,
                                                        child: child,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        // T6: Chapter caption —
                                        // bottom-right counterpart to
                                        // the progress % label on the
                                        // left. Both fade when controls
                                        // are visible so the bottom
                                        // overlay's row takes over.
                                        Positioned(
                                          right: 16,
                                          bottom: padding.bottom > 0
                                              ? padding.bottom + 4
                                              : 16,
                                          child: Opacity(
                                            opacity:
                                                (_showControls || hasBottomBar)
                                                    ? 0
                                                    : 1,
                                            child: ConstrainedBox(
                                              // Cap width at 45% of the
                                              // viewport so a long chapter
                                              // title cannot trample the
                                              // progress % on the left.
                                              constraints: BoxConstraints(
                                                maxWidth:
                                                    constraints.maxWidth * 0.45,
                                              ),
                                              child: _ControllerSelect<
                                                  (
                                                    List<ReaderChapter>,
                                                    int?,
                                                    ({int page, int count})?
                                                  )>(
                                                listenable: controller,
                                                selector: () => (
                                                  controller.chapters,
                                                  controller
                                                      .currentChapterIndex,
                                                  controller.realPage,
                                                ),
                                                builder: (context, slice, _) {
                                                  final loc =
                                                      AppLocalizations.of(
                                                          context)!;
                                                  final page = slice.$3;
                                                  final label = page != null
                                                      ? loc.readerPageOfCount(
                                                          page.page,
                                                          page.count)
                                                      : readerChapterSummaryLabel(
                                                          chapters: slice.$1,
                                                          currentChapterIndex:
                                                              slice.$2,
                                                          loc: loc,
                                                        );
                                                  return Text(
                                                    label,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    textAlign: TextAlign.right,
                                                    style: TextStyle(
                                                      fontFamily: NyanTypography
                                                          .uiFontFamily,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w400,
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .onSurface
                                                          .withValues(
                                                            alpha: isDark
                                                                ? 0.42
                                                                : 0.5,
                                                          ),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                          ),
                                        ),

                                        Positioned(
                                          left: 16,
                                          bottom: padding.bottom > 0
                                              ? padding.bottom + 4
                                              : 16,
                                          child: Opacity(
                                            opacity:
                                                (_showControls || hasBottomBar)
                                                    ? 0
                                                    : 1,
                                            child:
                                                ValueListenableBuilder<double>(
                                              valueListenable:
                                                  controller.progressListenable,
                                              builder: (context, progress, _) =>
                                                  Text(
                                                "${(progress * 100).round()}%",
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface
                                                      .withValues(
                                                          alpha: isDark
                                                              ? 0.42
                                                              : 0.5),
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      ),

                      // 2. Error View
                      _ControllerSelect<ReaderErrorState?>(
                        listenable: controller,
                        selector: () => controller.errorState,
                        builder: (context, errorState, _) {
                          if (errorState == null) {
                            return const SizedBox.shrink();
                          }
                          // Wrap in Positioned.fill to ensure it has size in the Stack
                          return Positioned.fill(
                            child: Container(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              child: ReaderErrorView(
                                errorState: errorState,
                                onBack: () => Navigator.pop(context),
                                onRetry: controller.retry,
                                action: _errorAction(controller, errorState),
                              ),
                            ),
                          );
                        },
                      ),

                      // 3. Edge Gesture Binding for Brightness
                      // Keep gesture preview on the shared controller to avoid
                      // duplicate writes through multiple state owners.
                      if (readerPrefs.edgeBrightnessGestureEnabled)
                        Positioned(
                          left: 0,
                          bottom: 0,
                          width: 50.0,
                          height: math.max(
                            72.0,
                            MediaQuery.of(context).size.height * 0.10,
                          ),
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onVerticalDragStart: (_) =>
                                _brightnessController.handleDragStart(),
                            onVerticalDragUpdate: (details) {
                              _brightnessController.handleDragUpdate(
                                details.primaryDelta ?? 0.0,
                                MediaQuery.of(context).size.height,
                              );
                            },
                            onVerticalDragEnd: (details) {
                              _brightnessController.handleInteractionEnd();
                            },
                            child: const SizedBox.expand(),
                          ),
                        ),

                      // 4a. Paper behind the status bar and the top bar's
                      // upper half; see 4b. With the brightness card open it
                      // also fills the gap between the two.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: MediaQuery.paddingOf(context).top +
                            (_brightnessPopoverOpen
                                ? ReaderBrightnessPopover.topOffset
                                : NyanSpacing.space12) +
                            NyanRadius.dock,
                        child: _chromePaper(controller),
                      ),

                      // 4. Top overlay — floating paper bar: back /
                      // title + author / sun (brightness) / bookmark /
                      // more. Inset on all 3 sides like OnePaperDock,
                      // so it reads as the same floating-chrome object
                      // (top+bottom matched set). Source: `reader.jsx`
                      // `ReaderTopBar`.
                      Positioned(
                        top: NyanSpacing.space12 +
                            MediaQuery.of(context).padding.top,
                        left: NyanSpacing.space12,
                        right: NyanSpacing.space12,
                        child: _ReaderTopOverlay(
                          visible: _showControls,
                          controller: controller,
                          onBack: () => _handleBackFromTopOverlay(
                            context,
                            controller,
                          ),
                          onToggleBookmark: () => _handleBookmarkFromTopOverlay(
                            context,
                            controller,
                          ),
                          onSearch: () => unawaited(
                              _openSearch(context, controller)),
                          onToggleBrightness: _toggleBrightnessPopover,
                          brightnessActive: _brightnessPopoverOpen,
                          onOpenSettings: () => Navigator.push(
                            context,
                            _canvasRoute(
                              controller,
                              (_) => const SettingsPage(),
                            ),
                          ),
                        ),
                      ),

                      // 4b. Paper under the dock's lower half and the
                      // navigation buttons: half a line of text would
                      // otherwise show between the two.
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: MediaQuery.paddingOf(context).bottom +
                            NyanSpacing.space12 +
                            NyanRadius.dock,
                        child: _chromePaper(controller),
                      ),

                      // 5. Tapping beside a grown sheet collapses the dock
                      // back to a resting bar; the chapter list also dims
                      // the page. Above the top bar, below the dock.
                      Positioned.fill(
                        child: IgnorePointer(
                          ignoring: _openSheet == null,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _collapseSheet,
                            child: AnimatedOpacity(
                              opacity: _openSheet != null ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 300),
                              curve: const Cubic(0.33, 0.9, 0.36, 1.0),
                              // Settings leave the page as it is: the reader
                              // is judging the text while changing it.
                              child: _openSheet == DockAction.chapters
                                  // Builder: read the canvas theme set above
                                  // the Scaffold, not the app's.
                                  ? Builder(
                                      builder: (context) => ColoredBox(
                                        color: Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0x94000000)
                                            : const Color(0x57282420),
                                      ),
                                    )
                                  : const SizedBox.expand(),
                            ),
                          ),
                        ),
                      ),

                      // 6. One Paper dock — floating panel that grows into
                      // a sheet (Settings / Chapters). Replaces the P4
                      // sticky strip. Brightness lives elsewhere (top-bar
                      // sun popover + left-edge drag), not in the dock.
                      // Slice: chapter stepper index/count are the only
                      // controller values the dock chrome reads.
                      _ControllerSelect<
                          (int?, int, ({int page, int count})?, bool)>(
                        listenable: controller,
                        selector: () => (
                          controller.currentChapterIndex,
                          controller.chapters.length,
                          controller.realPage,
                          _stepsByPage(controller),
                        ),
                        builder: (context, slice, _) => OnePaperDock(
                          visible: _showControls,
                          sheetOpen: _openSheet != null,
                          // Title/meta/body track [_displayedSheet] so
                          // content stays mounted through the collapse
                          // animation.
                          title: _sheetTitle(loc, _displayedSheet),
                          meta: _sheetMeta(controller, loc, _displayedSheet),
                          onGrabberTap: _collapseSheet,
                          maxSheetHeight: _displayedSheet == DockAction.settings
                              ? _settingsSheetHeight(context)
                              : _chapterSheetHeight(context),
                          footer: DockFooter(
                            sheetOpen: _openSheet != null,
                            chapterIndex:
                                slice.$4 ? slice.$3!.page - 1 : slice.$1 ?? -1,
                            chapterCount: slice.$4 ? slice.$3!.count : slice.$2,
                            placeLabel: switch (slice.$3) {
                              final page? => loc.readerPageOfCount(
                                  page.page, page.count),
                              null => null,
                            },
                            stepsByPage: slice.$4,
                            labelForProgress: (progress) =>
                                _labelForProgress(controller, loc, progress),
                            onSeek: (progress) =>
                                _seekToProgress(controller, progress),
                            progressListenable: controller.progressListenable,
                            activeAction: _openSheet,
                            onAction: (a) =>
                                _handleDockAction(a, context, controller),
                            onPrevChapter: () => _stepChapter(controller, -1),
                            onNextChapter: () => _stepChapter(controller, 1),
                          ),
                          child: _buildSheetChild(controller, _displayedSheet),
                        ),
                      ),

                      // 7. Brightness sun popover — a card under the top bar;
                      // above the dock (only mounts while open).
                      ReaderBrightnessPopover(
                        visible: _brightnessPopoverOpen,
                        controller: _brightnessController,
                        onDismiss: _closeBrightnessPopover,
                      ),

                      // 8. Rest Reminder overlay — full-screen eye-rest
                      // nudge after the configured reading interval.
                      // Listener(opaque) ensures the reader body's
                      // HitTestBehavior.opaque GestureDetector (item 1)
                      // is never reached by the hit-test walk while the
                      // overlay is visible, so the "Continue reading"
                      // button wins the gesture arena uncontested.
                      if (_showRestReminder)
                        Positioned.fill(
                          child: Listener(
                            behavior: HitTestBehavior.opaque,
                            child: ValueListenableBuilder<int>(
                              valueListenable: _restSecondsRemaining,
                              builder: (_, remaining, __) =>
                                  RestReminderOverlay(
                                remaining: remaining,
                                total: _kRestCountdownSeconds,
                                onSkip: _finishRestReminder,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // All reader chrome takes its light/dark from the canvas,
                // not the app: a dark canvas in a light app used to get
                // glaring cream bars.
                builder: (context, bgColor, child) {
                  return Theme(
                    data: _canvasTheme(context, bgColor),
                    child: Scaffold(
                      key: readerPageScaffoldKey,
                      backgroundColor: bgColor,
                      resizeToAvoidBottomInset: false,
                      body: child!,
                    ),
                  );
                },
              ),
            ); // end PopScope
          },
        );
      },
    );
  }

  /// P4: the bottom overlay is now a sticky strip rather than a modal sheet.
  /// Tapping the reader center toggles [_showControls]; the overlay widget
  /// renders inside the existing Stack and animates itself in/out.
  Future<void> _showQuickActionsBottomSheet(
    BuildContext context,
    ReaderController controller,
  ) async {
    if (_showControls) {
      _setControlsVisible(false);
      return;
    }
    _setControlsVisible(true);
    // Keep the chapter sync we always did before showing the overlay so the
    // chapter label is fresh when the dock appears.
    await controller.syncChapterAfterScroll();
    if (!mounted) return;
  }

  /// Page-coloured backing for the controls, there while they are.
  Widget _chromePaper(ReaderController controller) => IgnorePointer(
        child: AnimatedOpacity(
          opacity: _showControls ? 1 : 0,
          duration: const Duration(milliseconds: 160),
          child: _ControllerSelect<Color>(
            listenable: controller,
            selector: () => controller.backgroundColor,
            builder: (context, color, _) => ColoredBox(color: color),
          ),
        ),
      );

  // ── One Paper dock state machine ─────────────────────────────────────────

  /// Header title for the grown sheet (driven by [_displayedSheet]).
  String? _sheetTitle(AppLocalizations loc, DockAction? sheet) {
    switch (sheet) {
      case DockAction.chapters:
        return loc.readerDockChapters;
      // The tabs say enough, and the sheet is short.
      case DockAction.settings:
      case DockAction.bookmarks:
      case DockAction.highlights:
      case null:
        return null;
    }
  }

  /// Header trailing meta for the grown sheet ("184 chapters").
  String? _sheetMeta(
    ReaderController controller,
    AppLocalizations loc,
    DockAction? sheet,
  ) {
    switch (sheet) {
      case DockAction.chapters:
        return loc.chapterCount(controller.chapters.length);
      case DockAction.settings:
      case DockAction.bookmarks:
      case DockAction.highlights:
      case null:
        return null;
    }
  }

  /// The grown-sheet body — the existing settings / chapters widgets rendered
  /// chromeless inside the dock. Driven by [_displayedSheet] so content stays
  /// mounted through the collapse animation; `null` once fully collapsed.
  Widget? _buildSheetChild(ReaderController controller, DockAction? sheet) {
    switch (sheet) {
      case DockAction.settings:
        return ReaderMenu(
          controller: controller,
          scaffoldKey: readerPageScaffoldKey,
          brightnessController: _brightnessController,
          showSheetChrome: false,
          showHeader: false,
          onPickTxtEncoding: controller.book.format == 'txt'
              ? () => unawaited(_pickTxtEncoding(controller))
              : null,
        );
      case DockAction.chapters:
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: NyanSpacing.space8),
          child: ChapterListWidget(
            bookTitle: controller.book.title,
            bookAuthor: controller.book.knownAuthor ?? '',
            chapters: controller.chapters,
            currentChapterIndex: controller.currentChapterIndex,
            currentProgress: controller.currentProgress,
            maxSheetHeight: _chapterSheetHeight(context),
            showSheetChrome: false,
            showHeader: false,
            onChapterTap: (index, locator) async {
              if (_isChapterJumping) return;
              _isChapterJumping = true;
              _seekOrigin = null;
              try {
                await controller.jumpToChapter(index, locator);
                // The positioned list commits a programmatic jump in its next
                // frame. Keep the sheet mounted until then so its collapse
                // cannot race that first content paint into a blank viewport.
                await WidgetsBinding.instance.endOfFrame;
                if (mounted) _collapseSheet();
              } finally {
                _isChapterJumping = false;
              }
            },
          ),
        );
      case DockAction.bookmarks:
      case DockAction.highlights:
      case null:
        return null;
    }
  }

  /// Dispatch a dock footer action: chapters/settings grow the dock in place;
  /// bookmarks and highlights push destination pages (collapsing any open sheet first).
  void _handleDockAction(
    DockAction action,
    BuildContext context,
    ReaderController controller,
  ) {
    switch (action) {
      case DockAction.bookmarks:
        _collapseSheet();
        _pageTurns.cancelQueue();
        unawaited(_openBookmarksPage(context, controller));
      case DockAction.highlights:
        _collapseSheet();
        _pageTurns.cancelQueue();
        unawaited(_openHighlightsPage(context, controller));
      case DockAction.chapters:
      case DockAction.settings:
        _toggleSheet(action, controller);
    }
  }

  /// Grow the dock into [action]'s sheet, or collapse it if already open.
  void _toggleSheet(DockAction action, ReaderController controller) {
    final willOpen = _openSheet != action;
    if (willOpen && action == DockAction.chapters) {
      // Freshen the current-chapter highlight before the list appears.
      unawaited(controller.syncChapterAfterScroll());
    }
    if (willOpen) {
      _dismissTextSelection();
      _pageTurns.cancelQueue();
    }
    _sheetCloseTimer?.cancel();
    setState(() {
      if (willOpen) {
        _openSheet = action;
        _displayedSheet = action;
        // Opening a sheet implies chrome up + the brightness popover closed.
        _showControls = true;
        _brightnessPopoverOpen = false;
      } else {
        _openSheet = null;
        _scheduleDisplayedSheetClear();
      }
    });
  }

  /// Keeps the settings, with the dock's buttons and margin, within 45% of the
  /// screen, so more than half of the page stays in view.
  static double _settingsSheetHeight(BuildContext context) =>
      math.max(160, MediaQuery.sizeOf(context).height * 0.45 - 88);

  /// A long list, but its handle has to stay on a phone held sideways.
  static double _chapterSheetHeight(BuildContext context) {
    final media = MediaQuery.of(context);
    return math.min(520,
        media.size.height - media.padding.vertical - 88 - NyanSpacing.space12);
  }

  /// Collapse a grown sheet back to a resting dock.
  void _collapseSheet() {
    if (_openSheet == null) return;
    setState(() => _openSheet = null);
    _scheduleDisplayedSheetClear();
  }

  /// Clear the mounted sheet body after the collapse animation finishes, so the
  /// content fades out with the dock rather than vanishing on the first frame.
  void _scheduleDisplayedSheetClear() {
    _sheetCloseTimer?.cancel();
    // Matches OnePaperDock's --dur-grow (320ms) collapse.
    _sheetCloseTimer = Timer(const Duration(milliseconds: 320), () {
      if (!mounted || _openSheet != null || _displayedSheet == null) return;
      setState(() => _displayedSheet = null);
    });
  }

  /// Toggle the top-bar brightness popover (mutually exclusive with a sheet).
  void _toggleBrightnessPopover() {
    if (!_brightnessPopoverOpen) _dismissTextSelection();
    setState(() {
      _brightnessPopoverOpen = !_brightnessPopoverOpen;
      if (_brightnessPopoverOpen && _openSheet != null) {
        _openSheet = null;
        _scheduleDisplayedSheetClear();
      }
    });
  }

  void _closeBrightnessPopover() {
    if (!_brightnessPopoverOpen) return;
    setState(() => _brightnessPopoverOpen = false);
  }

  /// Step one chapter via the dock footer carets. Calls the existing
  /// [ReaderController.jumpToChapter] — pagination/position math is untouched.
  Future<void> _stepChapter(ReaderController controller, int delta) async {
    _seekOrigin = null;
    if (_stepsByPage(controller)) {
      _triggerPageTurn(forward: delta > 0);
      return;
    }
    final current = controller.currentChapterIndex;
    if (current == null) return;
    final target = current + delta;
    if (target < 0 || target >= controller.chapters.length) return;
    HapticFeedback.selectionClick();
    await controller.jumpToChapter(target, controller.chapters[target].locator);
  }

  /// A PDF without an outline only has a mark every ten pages, which is no
  /// chapter to step through.
  bool _stepsByPage(ReaderController controller) =>
      controller.realPage != null &&
      controller.chapters.every((chapter) => chapter.isSynthetic);

  /// Names the place [progress] leads to; null when the book has no chapters.
  String? _labelForProgress(
      ReaderController controller, AppLocalizations loc, double progress) {
    final position = controller.positionForProgress(progress);
    if (position == null) return null;
    final page = position.pageNumber;
    final pages = controller.realPage;
    if (page != null && pages != null) {
      return loc.readerPageOfCount(page, pages.count);
    }
    final index = controller.metaManager.chapterIndexFor(position);
    if (index == null) return null;
    return readerChapterSummaryLabel(
      chapters: controller.chapters,
      currentChapterIndex: index,
      loc: loc,
    );
  }

  /// End of a progress-bar drag. The place is saved like any other reading,
  /// by the regular autosave and on the way out, not by the jump itself.
  Future<void> _seekToProgress(
      ReaderController controller, double progress) async {
    final target = controller.positionForProgress(progress);
    if (target == null || _exiting) return;
    _pageTurns.cancelQueue();
    await jumpWithReturn(
      _canvasContext,
      controller,
      target,
      origin: _seekOrigin ??= controller.currentPosition,
      bottomClearance: _kDockClearance,
      onReturn: () => _seekOrigin = null,
    );
  }

  /// Top-bar back button: saves reading progress and shuts down brightness
  /// before popping. Mirrors the [PopScope.onPopInvokedWithResult] flow so both
  /// paths (hardware back / overlay back button) reach the same exit sequence.
  Future<void> _handleBackFromTopOverlay(
    BuildContext context,
    ReaderController controller,
  ) async {
    _setControlsVisible(false);
    await _exitReader(context, controller);
  }

  /// Single exit sequence: save progress, shut down brightness, pop. Shared
  /// by hardware back, the top-bar back button and the private-shelf lock.
  Future<void> _exitReader(
    BuildContext context,
    ReaderController controller,
  ) async {
    if (_exiting) return;
    _exiting = true;
    // Nothing may move the page under the exit save: `_exiting` now blocks
    // new turns, the queue is dropped, and a turn in flight lands first.
    _pageTurns.cancelQueue();
    await _pageTurns.settled();
    try {
      await controller.saveBeforeExit();
      await _brightnessController.shutdown();
    } catch (e) {
      // Still leave the page: a failed flush must not trap the reader open.
      debugPrint('Reader exit save failed: $e');
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  /// Top-bar bookmark button: bookmarks this page, or takes its bookmark away.
  Future<void> _handleBookmarkFromTopOverlay(
    BuildContext context,
    ReaderController controller,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final List<Map<String, dynamic>> removed;
    try {
      removed = await controller.togglePageBookmark();
    } catch (e) {
      debugPrint('[ReaderPage] Bookmark failed (${e.runtimeType})');
      if (mounted) _showToast(loc.bookmarkFailed, tone: NyanSnackTone.error);
      return;
    }
    // Adding needs no message: the button fills. Removing may take a note
    // with it, so it offers the way back.
    if (removed.isEmpty || !mounted) return;
    _showToast(
      loc.bookmarkRemoved,
      actionLabel: loc.undo,
      onActionTap: () => unawaited(() async {
        try {
          await controller.restoreBookmarks(removed);
        } catch (e) {
          debugPrint('[ReaderPage] Bookmark undo failed (${e.runtimeType})');
          if (mounted) {
            _showToast(loc.bookmarkFailed, tone: NyanSnackTone.error);
          }
        }
      }()),
    );
  }

  /// Under the reading canvas's theme, unlike this page's own context.
  BuildContext get _canvasContext =>
      readerPageScaffoldKey.currentContext ?? context;

  void _showToast(
    String message, {
    NyanSnackTone tone = NyanSnackTone.info,
    String? actionLabel,
    VoidCallback? onActionTap,
  }) =>
      SnackBarUtils.show(
        _canvasContext,
        message,
        tone: tone,
        actionLabel: actionLabel,
        onActionTap: onActionTap,
        bottomClearance: _showControls ? _kDockClearance : 0,
      );

  /// A page over the book in the canvas's light or dark, so nothing flashes at
  /// night. Follows the canvas live: the settings page can change it.
  Route<T> _canvasRoute<T>(ReaderController controller, WidgetBuilder builder) =>
      MaterialPageRoute<T>(
        builder: (_) => ListenableBuilder(
          listenable: controller,
          builder: (context, child) => NyanThemeScope(
            theme: _canvasTheme(context, controller.backgroundColor),
            child: child!,
          ),
          child: Builder(builder: builder),
        ),
      );

  Future<void> _openBookmarksPage(
    BuildContext context,
    ReaderController controller,
  ) async {
    _setControlsVisible(false);
    final result = await Navigator.push(
      context,
      _canvasRoute(
        controller,
        (_) => BookmarkListPage(
          bookId: controller.book.id,
          bookTitle: controller.book.title,
        ),
      ),
    );
    // The page deletes rows on its own.
    if (mounted) unawaited(controller.reloadBookmarks());
    if (result != null && result is Map<String, dynamic>) {
      await controller.handleBookmarkSelection(result);
    }
  }

  String _lastSearch = '';

  Future<void> _openSearch(
      BuildContext context, ReaderController controller) async {
    _setControlsVisible(false);
    _pageTurns.cancelQueue();
    final hit = await Navigator.push<ReaderSearchHit>(
      context,
      _canvasRoute(
        controller,
        (_) => ReaderSearchPage(
          controller: controller,
          isPrivate: _isPrivateBook,
          initialQuery: _lastSearch,
          onQueryChanged: (query) => _lastSearch = query,
        ),
      ),
    );
    if (hit == null || !mounted) return;
    controller.showFound(hit);
    await jumpWithReturn(_canvasContext, controller, hit.position);
  }

  Future<void> _openHighlightsPage(
    BuildContext context,
    ReaderController controller,
  ) async {
    _setControlsVisible(false);
    // NotesListPage pops with the tapped Highlight when onJumpToHighlight is
    // non-null. Passing a no-op enables the tap-to-navigate affordance; the
    // actual jump is handled here after the page returns.
    final result = await Navigator.push<Highlight>(
      context,
      _canvasRoute(
        controller,
        (_) => NotesListPage(
          bookId: controller.book.id,
          bookTitle: controller.book.title,
          isPdf: controller.book.format == 'pdf',
          onJumpToHighlight: (_) {},
        ),
      ),
    );
    if (!mounted) return;
    // NotesListPage edits the DB directly, so the reader's in-memory list is
    // stale on return — reload even when the user just backed out, otherwise
    // deleted highlights linger and saving a stale one overwrites a new note.
    await controller.loadHighlights();
    if (!mounted) return;
    if (result != null) {
      // Typed jump via the controller — this used to hand-build a JSON
      // payload and smuggle it through the bookmark-restore channel.
      await controller.openHighlight(result);
    }
  }

  /// The selection toolbar lives in the text's own overlay, so chrome or a
  /// sheet rising over the page would otherwise leave it floating on top
  /// (audit N14). Focus loss is what collapses a reader selection.
  void _dismissTextSelection() {
    if (_textSelections.hasSelection) FocusScope.of(context).unfocus();
  }

  void _setControlsVisible(bool visible) {
    if (visible) _dismissTextSelection();
    // Hiding chrome also collapses any grown sheet / brightness popover.
    if (_showControls == visible &&
        (visible || (_openSheet == null && !_brightnessPopoverOpen))) {
      return;
    }
    setState(() {
      _showControls = visible;
      if (!visible) {
        _seekOrigin = null;
        _openSheet = null;
        _brightnessPopoverOpen = false;
      }
    });
    if (visible) _boundController?.refreshPageBookmark();
    if (!visible) _scheduleDisplayedSheetClear();
  }

  void _showHighlightNoteDialog(
    BuildContext context,
    ReaderController controller,
    Highlight highlight,
  ) {
    showHighlightNoteDialog(
      context,
      highlight: highlight,
      onSave: (note, colorCode) async {
        // The dialog does not await onSave, so surface a failed write here or
        // the user would believe the note was saved.
        try {
          await controller.updateHighlight(
            highlight.id,
            note: note,
            colorCode: colorCode,
          );
        } catch (e) {
          debugPrint('[ReaderPage] Failed to save note: $e');
          if (!mounted || !context.mounted) return;
          SnackBarUtils.show(
            context,
            AppLocalizations.of(context)!.failedToSaveNote(e.toString()),
            tone: NyanSnackTone.error,
          );
        }
      },
      onDelete: () => controller.deleteHighlight(highlight.id),
    );
  }

  Future<void> _dispatchPageTurn(
    ReaderController controller, {
    required bool forward,
    required PageTurnRequest request,
  }) async {
    if (controller.settingsManager.preferences.pageTurnMode ==
        PageTurnMode.tap) {
      final smoothState = _smoothPageReaderKey.currentState;
      if (smoothState != null) {
        final before = controller.currentPosition?.toJson();
        await smoothState.playTurn(
          request: request,
          forward: forward,
          waitForReady: () => controller.waitForPagePresentation(request),
          readyIncludesPaint: controller.pageReadinessIncludesPaint,
          didMove: () => controller.currentPosition?.toJson() != before,
          dispatchTurn: () async {
            if (forward) {
              await controller.nextPage(request: request);
            } else {
              await controller.previousPage(request: request);
            }
          },
        );
        return;
      }
    }

    if (forward) {
      await controller.nextPage(request: request);
    } else {
      await controller.previousPage(request: request);
    }
  }
}

/// Select-style subscription for a [ChangeNotifier]: listens to
/// [listenable] but only rebuilds when the [selector] result changes
/// (record `==` compares fields). This is the P0-2 minimal-subscription
/// mechanism — a plain ListenableBuilder rebuilds on *every* notify, which
/// on this page means the 250ms chapter sync during scrolling.
///
/// [child] is passed through to [builder] untouched; keep heavy subtrees
/// there so the framework can skip rebuilding them entirely.
class _ControllerSelect<T> extends StatefulWidget {
  const _ControllerSelect({
    required this.listenable,
    required this.selector,
    required this.builder,
    this.child,
  });

  final Listenable listenable;
  final T Function() selector;
  final Widget Function(BuildContext context, T value, Widget? child) builder;
  final Widget? child;

  @override
  State<_ControllerSelect<T>> createState() => _ControllerSelectState<T>();
}

class _ControllerSelectState<T> extends State<_ControllerSelect<T>> {
  late T _value = widget.selector();

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_handleNotify);
  }

  @override
  void didUpdateWidget(_ControllerSelect<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.listenable, widget.listenable)) {
      oldWidget.listenable.removeListener(_handleNotify);
      widget.listenable.addListener(_handleNotify);
    }
    // Parent rebuilds carry fresh closures; re-evaluate so a stale slice
    // never survives a widget update.
    _value = widget.selector();
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_handleNotify);
    super.dispose();
  }

  void _handleNotify() {
    if (!mounted) return;
    final next = widget.selector();
    if (next == _value) return;
    setState(() => _value = next);
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _value, widget.child);
}
