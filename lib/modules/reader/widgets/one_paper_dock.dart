import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/nyan_radius.dart';
import '../../../core/theme/nyan_shadows.dart';
import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/theme/theme_presets.dart';
import '../../../core/ui/nyan_icons.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../../../l10n/app_localizations.dart';

/// The four persistent dock actions. Brightness intentionally lives elsewhere
/// (top-bar sun popover + left-edge vertical drag), per the One Paper model.
enum DockAction { chapters, bookmarks, highlights, settings }

// Animation tokens (colors_and_type.css):
//   --dur-grow 320ms · --dur-chrome 280ms · --ease-paper cubic(0.33,0.9,0.36,1)
const Duration _kDurGrow = Duration(milliseconds: 320);
const Duration _kDurChrome = Duration(milliseconds: 280);
const Curve _kEasePaper = Cubic(0.33, 0.9, 0.36, 1.0);

/// "One Paper" reader chrome — a single floating paper panel that is a **dock**
/// when collapsed and a **sheet** when grown. Same width, inset, surface, and
/// shadow either way; the radius eases `r-dock` (24) → `r-sheet` (28) and the
/// body grows in place. The [footer] is always pinned at the base.
///
/// Place inside a `Stack` (it returns a [Positioned]); the parent owns the
/// canvas recede + scrim (the depth response). Pass [visible] for immersive
/// show/hide and [sheetOpen] to grow the dock into a sheet.
///
/// Source: `components/reader.jsx` `OnePaperDock`; `ReaderScreen.jsx`.
class OnePaperDock extends StatelessWidget {
  const OnePaperDock({
    super.key,
    required this.visible,
    required this.sheetOpen,
    required this.footer,
    this.title,
    this.meta,
    this.child,
    this.onGrabberTap,
    this.maxSheetHeight = 520,
  });

  /// Immersive visibility — when false the whole panel slides off the bottom.
  final bool visible;

  /// When true the dock is grown into a sheet (body revealed, radius → 28).
  final bool sheetOpen;

  /// Always-pinned base — typically a [DockFooter].
  final Widget footer;

  /// Grown-sheet header title (e.g. "Reading Settings" / "Chapters").
  final String? title;

  /// Grown-sheet header trailing meta (e.g. "42% read" / "18 chapters").
  final String? meta;

  /// Grown-sheet body (the settings panels / chapter list). It gets what is
  /// left of [maxSheetHeight] and has to scroll by itself.
  final Widget? child;

  /// Tapping the grabber collapses the sheet back to a dock.
  final VoidCallback? onGrabberTap;

  /// Cap on the grown body height, grabber and title included.
  final double maxSheetHeight;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final isDark = nyan.brightness == Brightness.dark;

    // Grabber tint (--grabber): primary @ 36% light / 50% dark.
    final grabberColor = nyan.primary.withValues(alpha: isDark ? 0.5 : 0.36);
    // --chrome-edge: invisible in light, a divider ring in dark.
    final chromeEdge = isDark ? nyan.divider : Colors.transparent;

    final body = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      // Grabber and title stay put; the child scrolls on its own.
      child: Padding(
        // No room at the bottom: what scrolls ends at the buttons' line.
        padding: const EdgeInsets.symmetric(horizontal: 14.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Grabber — also a collapse affordance.
            Semantics(
              button: true,
              label: MaterialLocalizations.of(context).closeButtonLabel,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onGrabberTap,
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 10),
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: grabberColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ),
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  2,
                  0,
                  2,
                  NyanSpacing.space12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: NyanTypography.uiFontFamily,
                          fontSize: NyanTypography.section, // 20
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                          letterSpacing: -0.2,
                          color: nyan.textPrimary,
                        ),
                      ),
                    ),
                    if (meta != null) ...[
                      const SizedBox(width: NyanSpacing.space8),
                      Text(
                        meta!,
                        style: TextStyle(
                          fontFamily: NyanTypography.uiFontFamily,
                          fontSize: NyanTypography.meta, // 13
                          fontWeight: FontWeight.w400,
                          height: 1.35,
                          color: nyan.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (child != null) Flexible(child: child!),
          ],
        ),
      ),
    );

    final dock = GestureDetector(
      // Consume stray taps on the panel so they don't bubble to the reader
      // body's GestureDetector and toggle the chrome off.
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: AnimatedContainer(
        duration: _kDurChrome,
        curve: _kEasePaper,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          // Floats over the reader canvas (Sumi #242424 > flat surface #1E1E1E),
          // so it must rise to surfaceRaised to out-step the page behind it.
          color: nyan.surfaceRaised,
          border: Border.all(color: chromeEdge, width: 1),
          borderRadius: BorderRadius.circular(
            sheetOpen ? NyanRadius.sheet : NyanRadius.dock,
          ),
          boxShadow: NyanShadows.lightCard(nyan),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Grow region: reveal the body from 0 → full height (clipped).
            ClipRect(
              child: AnimatedAlign(
                alignment: Alignment.topCenter,
                heightFactor: sheetOpen ? 1.0 : 0.0,
                duration: _kDurGrow,
                curve: _kEasePaper,
                child: body,
              ),
            ),
            footer,
          ],
        ),
      ),
    );

    return Positioned(
      left: NyanSpacing.space12,
      right: NyanSpacing.space12,
      bottom: NyanSpacing.space12 + bottomInset,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          // translateY(140%) when hidden, per spec.
          offset: visible ? Offset.zero : const Offset(0, 1.4),
          duration: _kDurGrow,
          curve: _kEasePaper,
          child: AnimatedOpacity(
            opacity: visible ? 1.0 : 0.0,
            duration: _kDurChrome,
            curve: _kEasePaper,
            child: RepaintBoundary(child: dock),
          ),
        ),
      ),
    );
  }
}

/// The persistent base of the One Paper panel: a chapter stepper flanking a
/// thin progress bar (shown only when collapsed), then the three actions.
/// The stepper carets are the only chapter-nav affordance in the dock model.
///
/// Source: `components/reader.jsx` `DockFooter`.
class DockFooter extends StatelessWidget {
  const DockFooter({
    super.key,
    required this.sheetOpen,
    required this.chapterIndex,
    required this.chapterCount,
    required this.progressListenable,
    required this.activeAction,
    required this.onAction,
    this.onPrevChapter,
    this.onNextChapter,
    this.placeLabel,
    this.stepsByPage = false,
    this.labelForProgress,
    this.onSeek,
  });

  final bool sheetOpen;

  /// 0-based current chapter; may be `-1` when unknown.
  final int chapterIndex;
  final int chapterCount;

  final ValueListenable<double> progressListenable;
  final DockAction? activeAction;
  final void Function(DockAction) onAction;
  final VoidCallback? onPrevChapter;
  final VoidCallback? onNextChapter;

  /// Replaces "Chapter n of N" where the book counts pages.
  final String? placeLabel;

  /// The carets move by one page: a PDF without an outline has no chapters.
  final bool stepsByPage;

  /// Names the place a drag would lead to; null keeps the current label.
  final String? Function(double progress)? labelForProgress;

  /// Goes to a place once the drag ends. The bar cannot be dragged without it.
  final Future<void> Function(double progress)? onSeek;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    final atStart = chapterIndex <= 0;
    final atEnd = chapterCount <= 0 || chapterIndex >= chapterCount - 1;

    // Design `DockFooter`: the collapsed stepper centre reads "Chapter n of N"
    // (not the chapter title — the sheet header carries the title). Uses the
    // same chapterIndex/chapterCount as the TOC, so the two stay consistent
    // (AGENTS.md §3.6). Falls back to 1-based clamps when the index is unknown.
    final rangeLabel = placeLabel ??
        loc.chapterOfCount(
          chapterIndex >= 0 ? chapterIndex + 1 : 1,
          chapterCount > 0 ? chapterCount : 1,
        );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: _kEasePaper,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: sheetOpen ? nyan.divider : Colors.transparent,
            width: 1,
          ),
        ),
      ),
      child: AnimatedSize(
        duration: _kDurGrow,
        curve: _kEasePaper,
        alignment: Alignment.bottomCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!sheetOpen)
              _buildProgressStepper(nyan, loc, atStart, atEnd, rangeLabel),
            _buildActions(nyan, loc),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressStepper(
    NyanTheme nyan,
    AppLocalizations loc,
    bool atStart,
    bool atEnd,
    String rangeLabel,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        NyanSpacing.space8,
        NyanSpacing.space12,
        NyanSpacing.space8,
        NyanSpacing.space4,
      ),
      child: Row(
        // On the bar's line, not halfway between the bar and its label.
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _StepCaret(
            icon: NyanIcons.chevronLeft,
            label: stepsByPage ? loc.readerPreviousPage : loc.previousChapter,
            color: nyan.textSecondary,
            disabled: atStart,
            onTap: atStart ? null : onPrevChapter,
          ),
          Expanded(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: NyanSpacing.space4),
              child: _ProgressScrubber(
                progressListenable: progressListenable,
                label: rangeLabel,
                labelForProgress: labelForProgress,
                onSeek: onSeek,
              ),
            ),
          ),
          _StepCaret(
            icon: NyanIcons.chevronRight,
            label: stepsByPage ? loc.readerNextPage : loc.nextChapter,
            color: nyan.textSecondary,
            disabled: atEnd,
            onTap: atEnd ? null : onNextChapter,
          ),
        ],
      ),
    );
  }

  Widget _buildActions(NyanTheme nyan, AppLocalizations loc) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        NyanSpacing.space8,
        sheetOpen ? 6 : NyanSpacing.space8,
        NyanSpacing.space8,
        sheetOpen ? 10 : NyanSpacing.space12,
      ),
      child: Row(
        children: [
          _ActionTile(
            action: DockAction.chapters,
            icon: NyanIcons.tableOfContents,
            label: loc.readerDockChapters,
            selected: activeAction == DockAction.chapters,
            onTap: () => onAction(DockAction.chapters),
          ),
          _ActionTile(
            action: DockAction.bookmarks,
            icon: NyanIcons.bookmark,
            label: loc.bookmarks,
            selected: activeAction == DockAction.bookmarks,
            onTap: () => onAction(DockAction.bookmarks),
          ),
          _ActionTile(
            action: DockAction.highlights,
            icon: NyanIcons.highlights,
            label: loc.readerDockHighlights,
            selected: activeAction == DockAction.highlights,
            onTap: () => onAction(DockAction.highlights),
          ),
          _ActionTile(
            action: DockAction.settings,
            // Design `DockFooter` uses the "Aa" (title) glyph for Settings —
            // the reader settings are typography-led. `NyanIcons.fontSize`
            // maps to Phosphor `textAa`.
            icon: NyanIcons.fontSize,
            label: loc.settingsTitle,
            selected: activeAction == DockAction.settings,
            onTap: () => onAction(DockAction.settings),
          ),
        ],
      ),
    );
  }
}

/// The progress bar and the line above it. Dragging only previews: the label
/// names the place under the finger, and the book moves when it is let go.
class _ProgressScrubber extends StatefulWidget {
  const _ProgressScrubber({
    required this.progressListenable,
    required this.label,
    required this.labelForProgress,
    required this.onSeek,
  });

  final ValueListenable<double> progressListenable;
  final String label;
  final String? Function(double progress)? labelForProgress;
  final Future<void> Function(double progress)? onSeek;

  @override
  State<_ProgressScrubber> createState() => _ProgressScrubberState();
}

class _ProgressScrubberState extends State<_ProgressScrubber> {
  /// Where the thumb is held; null while it follows the book.
  double? _target;
  int _serial = 0;

  void _hold(double value) {
    _serial++;
    setState(() => _target = value);
  }

  Future<void> _release(double value) async {
    _hold(value);
    final serial = _serial;
    try {
      await widget.onSeek!(value);
    } finally {
      // The thumb waits here for the book, or it would flash back to the old
      // place. A newer drag owns it by then.
      if (mounted && serial == _serial) setState(() => _target = null);
    }
  }

  static String _percent(double value) => '${(value * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    final canSeek = widget.onSeek != null;
    return ValueListenableBuilder<double>(
      valueListenable: widget.progressListenable,
      builder: (context, progress, _) {
        final target = _target;
        final value = (target ?? progress).clamp(0.0, 1.0);
        final label = target == null
            ? widget.label
            : widget.labelForProgress?.call(target) ?? widget.label;
        return SizedBox(
          height: 56,
          child: Stack(
            children: [
              Positioned(
                top: NyanSpacing.space4,
                left: 0,
                right: 0,
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: NyanTypography.uiFontFamily,
                            fontSize: 12,
                            height: 1.0,
                            fontWeight: FontWeight.w400,
                            color: target == null
                                ? nyan.textMuted
                                : nyan.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: NyanSpacing.space8),
                      Text(
                        _percent(value),
                        style: TextStyle(
                          fontFamily: NyanTypography.monoFontFamily,
                          fontSize: 12,
                          height: 1.0,
                          fontWeight: FontWeight.w500,
                          color: nyan.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: NyanSpacing.minTapTarget,
                child: MediaQuery(
                  // A slider falls behind the finger by the distance it takes
                  // to call a touch a drag. Nothing else here takes drags, so
                  // that can be short.
                  data: MediaQuery.of(context).copyWith(
                    gestureSettings: const DeviceGestureSettings(touchSlop: 2),
                  ),
                  child: MergeSemantics(
                    child: Semantics(
                      label: loc.readingProgress,
                      child: SliderTheme(
                        data: SliderThemeData(
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 7,
                            elevation: 0,
                            pressedElevation: 0,
                          ),
                          overlayShape: SliderComponentShape.noOverlay,
                          activeTrackColor: nyan.primary,
                          inactiveTrackColor:
                              nyan.textPrimary.withValues(alpha: 0.11),
                          thumbColor: nyan.primary,
                        ),
                        child: Slider(
                          padding: EdgeInsets.zero,
                          value: value,
                          semanticFormatterCallback: (_) =>
                              '$label, ${_percent(value)}',
                          onChangeStart: canSeek ? _hold : null,
                          onChanged: canSeek ? _hold : null,
                          onChangeEnd: canSeek
                              ? (value) => unawaited(_release(value))
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Chapter stepper caret. Visual icon is 20pt; hit target is the spec's
/// 44pt (`DockFooter.jsx` `step()`), matching `NyanSpacing.minTapTarget`.
class _StepCaret extends StatelessWidget {
  const _StepCaret({
    required this.icon,
    required this.label,
    required this.color,
    required this.disabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: NyanSpacing.minTapTarget,
      height: NyanSpacing.minTapTarget,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(NyanRadius.chip),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(NyanRadius.chip),
          child: Center(
            // Disabled = dimmed glyph (no Opacity widget — avoids saveLayer).
            child: Icon(
              icon,
              size: 20,
              color: color.withValues(alpha: disabled ? 0.32 : 1.0),
              semanticLabel: label,
            ),
          ),
        ),
      ),
    );
  }
}

/// One of the three dock actions: icon over label, matcha-tinted when active.
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.action,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final DockAction action;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final color = selected ? nyan.primaryDeep : nyan.textSecondary;
    final radius = BorderRadius.circular(NyanRadius.control);

    return Expanded(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: selected,
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: _kEasePaper,
                decoration: BoxDecoration(
                  color: selected
                      ? nyan.primary.withValues(alpha: 0.12)
                      : Colors.transparent,
                  borderRadius: radius,
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: NyanSpacing.space8,
                  horizontal: NyanSpacing.space4,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 24, color: color),
                    const SizedBox(height: 5),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: NyanTypography.uiFontFamily,
                        fontSize: 12,
                        height: 1.0,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                        color: color,
                      ),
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
