import 'package:flutter/material.dart';

import '../../../core/models/book.dart';
import '../../../core/theme/nyan_radius.dart';
import '../../../core/theme/nyan_shadows.dart';
import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/nyan_book_grid_card.dart';
import '../../../core/ui/components/nyan_reading_progress.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../../../l10n/app_localizations.dart';

/// Paper under a run of [BookListRow]s; painted by a [DecoratedSliver], so the
/// rows stay lazy.
BoxDecoration bookListDecoration(BuildContext context) => BoxDecoration(
      color: context.nyanTheme.surface,
      borderRadius: BorderRadius.circular(NyanRadius.cardNested),
      boxShadow: NyanShadows.subtle(context.nyanTheme),
    );

/// A book in the list view of the shelf and of the search page.
class BookListRow extends StatelessWidget {
  const BookListRow({
    super.key,
    required this.book,
    this.isSelected = false,
    this.isSelectionMode = false,
    this.isSourceMissing = false,
    this.showDivider = true,
    required this.onTap,
    this.onLongPress,
  });

  final Book book;
  final bool isSelected;
  final bool isSelectionMode;
  final bool isSourceMissing;

  /// A line above; not for the first row.
  final bool showDivider;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    final progress = book.currentProgress;
    final details = [
      book.knownAuthor ?? loc.unknownAuthor,
      if (isSourceMissing) loc.fileNotFound,
    ];
    return Semantics(
      container: true,
      button: true,
      selected: isSelectionMode ? isSelected : null,
      label: [
        book.title,
        ...details,
        book.format.toUpperCase(),
        if (progress > 0) NyanReadingProgress.percent(progress),
      ].join(', '),
      onTap: onTap,
      onLongPress: onLongPress,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: NyanSpacing.space12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: showDivider
                  ? Border(top: BorderSide(color: nyan.surfaceMuted))
                  : null,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: NyanSpacing.space12),
              child: Row(
                spacing: NyanSpacing.space12,
                children: [
                  SizedBox(
                    width: 44,
                    child: NyanSelectableCover(
                      book: book,
                      isSelected: isSelected,
                      isSelectionMode: isSelectionMode,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: NyanSpacing.space4,
                      children: [
                        Text(
                          book.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: NyanTypography.uiFontFamily,
                            fontSize: NyanTypography.row,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                            color: nyan.textPrimary,
                          ),
                        ),
                        Text(
                          details.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: NyanTypography.uiFontFamily,
                            fontSize: NyanTypography.small,
                            height: 1.3,
                            color: isSourceMissing
                                ? nyan.errorPrimaryTextColor
                                : nyan.textSecondary,
                          ),
                        ),
                        if (progress > 0) NyanReadingProgress(value: progress),
                      ],
                    ),
                  ),
                  NyanFormatBadge(
                      format: book.format, color: nyan.surfaceMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
