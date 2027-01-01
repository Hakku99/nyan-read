part of 'reader_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Reader chrome overlays.
//
// One Paper (2026-06): the bottom control surface is now the floating
// `OnePaperDock` (see `widgets/one_paper_dock.dart`) built directly in
// `reader_page.dart`. The old P4 sticky bottom strip + its modal-sheet
// destinations (brightness / settings / chapters) were removed — Settings and
// Chapters now grow the dock in place; Bookmarks pushes a page. Only the
// floating top bar lives here.
// ─────────────────────────────────────────────────────────────────────────────

const Duration _kReaderOverlayAnimDuration = Duration(milliseconds: 220);
const Curve _kReaderOverlayAnimCurve = Curves.easeOutCubic;

// ─────────────────────────────────────────────────────────────────────────────
// Top overlay — slides in from the top, a floating paper bar.
// Per ReaderScreen.jsx spec: back button | title + author | bookmark | more.
// ─────────────────────────────────────────────────────────────────────────────

/// Sticky top-strip overlay showing book title/author and quick action buttons.
/// [visible] drives an AnimatedSlide + AnimatedOpacity; offset is `(0, -1)` when
/// hidden so it slides up off-screen.
class _ReaderTopOverlay extends StatelessWidget {
  const _ReaderTopOverlay({
    required this.visible,
    required this.controller,
    required this.onBack,
    required this.onToggleBookmark,
    required this.onSearch,
    required this.onToggleBrightness,
    required this.brightnessActive,
    required this.onOpenSettings,
  });

  final bool visible;
  final ReaderController controller;
  final VoidCallback onBack;
  final VoidCallback onToggleBookmark;
  final VoidCallback onSearch;
  final VoidCallback onToggleBrightness;
  final bool brightnessActive;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) => NyanFloating(builder: _buildBar);

  Widget _buildBar(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, -1),
        duration: _kReaderOverlayAnimDuration,
        curve: _kReaderOverlayAnimCurve,
        child: AnimatedOpacity(
          opacity: visible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: GestureDetector(
            // Consume taps so they don't fall through to the reader body.
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: nyan.surface,
                border: Border.all(color: nyan.floatingEdge),
                boxShadow: NyanShadows.lightCard(nyan),
                borderRadius: BorderRadius.circular(NyanRadius.paperDialog),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: NyanSpacing.space8,
                  vertical: 7,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _TopOverlayIconButton(
                      icon: NyanIcons.back,
                      label: MaterialLocalizations.of(context)
                          .backButtonTooltip,
                      color: nyan.textPrimary,
                      iconSize: 22,
                      onTap: onBack,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: NyanSpacing.space4,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              controller.book.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: NyanTypography.uiFontFamily,
                                fontSize: NyanTypography.body,
                                fontWeight: FontWeight.w600,
                                height: 1.25,
                                color: nyan.textPrimary,
                              ),
                            ),
                            if (controller.book.knownAuthor case final author?) ...[
                              const SizedBox(height: 1),
                              Text(
                                author,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: NyanTypography.uiFontFamily,
                                  fontSize: NyanTypography.small,
                                  fontWeight: FontWeight.w400,
                                  height: 1.3,
                                  color: nyan.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (controller.engine.searchCapability != null)
                      _TopOverlayIconButton(
                        icon: NyanIcons.search,
                        label: loc.readerSearchHint,
                        color: nyan.textSecondary,
                        iconSize: 21,
                        onTap: onSearch,
                      ),
                    _TopOverlayIconButton(
                      icon: NyanIcons.sun,
                      label: loc.readerBrightness,
                      color: nyan.textSecondary,
                      iconSize: 21,
                      active: brightnessActive,
                      onTap: onToggleBrightness,
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: controller.pageBookmarkedListenable,
                      builder: (context, marked, _) => _TopOverlayIconButton(
                        icon: marked
                            ? NyanIcons.bookmarkFilled
                            : NyanIcons.bookmark,
                        label: marked ? loc.removeBookmark : loc.addBookmark,
                        color:
                            marked ? nyan.primary : nyan.textSecondary,
                        iconSize: 21,
                        onTap: onToggleBookmark,
                      ),
                    ),
                    _TopOverlayIconButton(
                      icon: NyanIcons.moreHorizontal,
                      label: loc.appSettings,
                      color: nyan.textSecondary,
                      iconSize: 21,
                      onTap: onOpenSettings,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon button used inside [_ReaderTopOverlay]. Visual chip is 40×40; the outer SizedBox
/// still guarantees [NyanSpacing.minTapTarget] (44×44) without relying on
/// InkResponse's hit-test expansion, which varies by platform.
class _TopOverlayIconButton extends StatelessWidget {
  const _TopOverlayIconButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.iconSize = 21,
    this.active = false,
  });

  final IconData icon;

  /// Spoken by screen readers, and shown on a long press.
  final String label;
  final Color color;
  final VoidCallback onTap;
  final double iconSize;

  /// Its panel is open (the brightness button).
  final bool active;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Tooltip(
      message: label,
      child: InkResponse(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        radius: 24,
        child: SizedBox(
          width: NyanSpacing.minTapTarget,
          height: NyanSpacing.minTapTarget,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                border: Border.all(
                    color: active ? nyan.primary : Colors.transparent,
                    width: 1.5),
                borderRadius: BorderRadius.circular(NyanRadius.paperControl),
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: iconSize,
                  color: active ? nyan.textPrimary : color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
