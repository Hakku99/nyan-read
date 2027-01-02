import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../theme/nyan_radius.dart';
import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_icons.dart';
import '../nyan_theme_context.dart';
import 'nyan_book_cover.dart';
import 'nyan_reading_progress.dart';

/// A book on the shelf grid: cover, progress and two lines of title
/// (AGENTS.md §4.3).
class NyanBookGridCard extends StatelessWidget {
  const NyanBookGridCard({
    super.key,
    required this.book,
    this.isSelected = false,
    this.isSelectionMode = false,
    this.isSourceMissing = false,
    this.missingLabel = '',
    required this.onTap,
    this.onLongPress,
  });

  final Book book;
  final bool isSelected;
  final bool isSelectionMode;

  /// The book's file is gone; [missingLabel] says so.
  final bool isSourceMissing;
  final String missingLabel;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  static const double _titleLineHeight = 1.36;

  /// Three covers in a row. The titles below them grow with the system font.
  static SliverGridDelegate gridDelegate(BuildContext context) {
    const gap = NyanSpacing.space12;
    final cover = (MediaQuery.sizeOf(context).width -
            2 * NyanSpacing.space16 -
            2 * gap) /
        3 /
        NyanBookCover.aspectRatio;
    // Lines are laid out in whole pixels.
    final title = 2 *
        (MediaQuery.textScalerOf(context).scale(NyanTypography.label) *
                _titleLineHeight)
            .ceil();
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      crossAxisSpacing: gap,
      mainAxisSpacing: NyanSpacing.space16,
      mainAxisExtent: (cover +
              2 * NyanSpacing.space8 +
              NyanReadingProgress.thickness +
              title)
          .ceilToDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final progress = book.currentProgress;
    return Semantics(
      container: true,
      button: true,
      selected: isSelectionMode ? isSelected : null,
      label: [
        book.title,
        book.format.toUpperCase(),
        if (progress > 0) NyanReadingProgress.percent(progress),
        if (isSourceMissing) missingLabel,
      ].join(', '),
      onTap: onTap,
      onLongPress: onLongPress,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NyanSelectableCover(
              book: book,
              isSelected: isSelected,
              isSelectionMode: isSelectionMode,
              isSourceMissing: isSourceMissing,
              showFormat: true,
            ),
            const SizedBox(height: NyanSpacing.space8),
            // Kept free on an unread book, so the titles of a row line up.
            SizedBox(
              height: NyanReadingProgress.thickness,
              child: progress > 0
                  ? NyanReadingProgress(value: progress, labelled: false)
                  : null,
            ),
            const SizedBox(height: NyanSpacing.space8),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: NyanTypography.uiFontFamily,
                fontSize: NyanTypography.label,
                fontWeight: FontWeight.w500,
                height: _titleLineHeight,
                color: nyan.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A cover with the marks of multi-select: a ring around it and a tick in its
/// lower corner, clear of the title label.
class NyanSelectableCover extends StatelessWidget {
  const NyanSelectableCover({
    super.key,
    required this.book,
    required this.isSelected,
    required this.isSelectionMode,
    this.isSourceMissing = false,
    this.showFormat = false,
  });

  final Book book;
  final bool isSelected;
  final bool isSelectionMode;
  final bool isSourceMissing;

  /// Puts the file type in the upper corner.
  final bool showFormat;

  static const double _ringGap = 2.5;
  static const double _ringWidth = 2.5;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        NyanBookCover(book: book),
        if (showFormat)
          Positioned(
            top: 6,
            right: 6,
            child: NyanFormatBadge(
              format: book.format,
              color: nyan.surface.withValues(alpha: 0.88),
            ),
          ),
        if (isSelectionMode && isSelected)
          Positioned.fill(
            left: -_ringGap - _ringWidth,
            top: -_ringGap - _ringWidth,
            right: -_ringGap - _ringWidth,
            bottom: -_ringGap - _ringWidth,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                    NyanRadius.chip + _ringGap + _ringWidth),
                // Off the cover: no picture can swallow it.
                border: Border.all(color: nyan.primary, width: _ringWidth),
              ),
            ),
          ),
        if (isSourceMissing)
          Positioned(
            left: NyanSpacing.space4,
            bottom: NyanSpacing.space4,
            child: _CoverBadge(
              color: nyan.surface,
              edge: nyan.errorPrimaryTextColor,
              icon: NyanIcons.warning,
              iconColor: nyan.errorPrimaryTextColor,
            ),
          ),
        if (isSelectionMode)
          Positioned(
            // Over the corner of a thumbnail: inside, it would hide the cover.
            right: showFormat ? NyanSpacing.space4 : -NyanSpacing.space4,
            bottom: showFormat ? NyanSpacing.space4 : -NyanSpacing.space4,
            child: isSelected
                ? _CoverBadge(
                    color: nyan.primary,
                    edge: nyan.surface,
                    icon: NyanIcons.check,
                    iconColor: nyan.onPrimary,
                  )
                : _CoverBadge(
                    color: nyan.surface,
                    edge: Color.lerp(nyan.surface, nyan.textSecondary, 0.45)!),
          ),
      ],
    );
  }
}

/// The file type of a book, as a small label. Read out with the book.
class NyanFormatBadge extends StatelessWidget {
  const NyanFormatBadge({super.key, required this.format, required this.color});

  final String format;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 6, vertical: NyanSpacing.space4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(NyanRadius.chip),
        border: Border.all(
            color: nyan.divider.withValues(alpha: 0.44), width: 0.5),
      ),
      child: Text(
        format.toUpperCase(),
        style: TextStyle(
          fontFamily: NyanTypography.uiFontFamily,
          fontSize: NyanTypography.formatBadge,
          fontWeight: FontWeight.w600,
          height: 1,
          color: nyan.primaryDeep,
        ),
      ),
    );
  }
}

class _CoverBadge extends StatelessWidget {
  const _CoverBadge({
    required this.color,
    required this.edge,
    this.icon,
    this.iconColor,
  });

  final Color color;
  final Color edge;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) => Container(
        width: NyanSpacing.space24,
        height: NyanSpacing.space24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: edge, width: 1.5),
        ),
        child: icon == null ? null : Icon(icon, size: 14, color: iconColor),
      );
}
