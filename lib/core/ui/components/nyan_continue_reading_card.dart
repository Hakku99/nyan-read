import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/book.dart';
import '../../theme/nyan_radius.dart';
import '../../theme/nyan_shadows.dart';
import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_icons.dart';
import '../nyan_theme_context.dart';
import 'nyan_book_cover.dart';
import 'nyan_reading_progress.dart';

/// "Reading now" (AGENTS.md §4.3): cover, title, chapter and progress, nothing
/// else. A tap goes on reading; [onToggleCollapse] folds it to one line.
class NyanContinueReadingCard extends StatelessWidget {
  const NyanContinueReadingCard({
    super.key,
    required this.book,
    this.chapter,
    this.collapsed = false,
    required this.onContinue,
    required this.onToggleCollapse,
  });

  final Book book;

  /// Unknown until the book was read once since this was first kept.
  final String? chapter;
  final bool collapsed;

  /// Null while the card cannot be used; it stays as it is then.
  final VoidCallback? onContinue;
  final VoidCallback? onToggleCollapse;

  static const double _coverWidth = 64;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    final material = MaterialLocalizations.of(context);
    final chapter = this.chapter;

    TextStyle style(double size, {FontWeight? weight, bool quiet = false}) =>
        TextStyle(
          fontFamily: NyanTypography.uiFontFamily,
          fontSize: size,
          fontWeight: weight ?? FontWeight.w400,
          height: 1.35,
          color: quiet ? nyan.textSecondary : nyan.textPrimary,
        );
    final eyebrow =
        Text(loc.readingNow, style: style(NyanTypography.small, quiet: true));

    final Widget content = collapsed
        ? Padding(
            padding: const EdgeInsets.only(left: NyanSpacing.space12),
            child: Row(
              spacing: NyanSpacing.space8,
              children: [
                eyebrow,
                Expanded(
                  child: Text(
                    book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style(NyanTypography.label, weight: FontWeight.w600),
                  ),
                ),
                Text(
                  NyanReadingProgress.percent(book.currentProgress),
                  style: style(NyanTypography.small, quiet: true),
                ),
              ],
            ),
          )
        : Padding(
            padding: const EdgeInsets.fromLTRB(NyanSpacing.space12,
                NyanSpacing.space12, 0, NyanSpacing.space12),
            child: Row(
              spacing: NyanSpacing.space12,
              children: [
                SizedBox(width: _coverWidth, child: NyanBookCover(book: book)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      eyebrow,
                      Text(
                        book.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            style(NyanTypography.row, weight: FontWeight.w600),
                      ),
                      if (chapter != null)
                        Text(
                          chapter,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style(NyanTypography.small, quiet: true),
                        ),
                      const SizedBox(height: NyanSpacing.space8),
                      NyanReadingProgress(value: book.currentProgress),
                    ],
                  ),
                ),
              ],
            ),
          );

    return AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: nyan.surface,
          borderRadius: BorderRadius.circular(NyanRadius.cardNested),
          boxShadow: NyanShadows.subtle(nyan),
        ),
        child: Row(
          crossAxisAlignment: collapsed
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Expanded(
              child: MergeSemantics(
                child: Semantics(
                  button: true,
                  enabled: onContinue != null,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onContinue,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          minHeight: NyanSpacing.minTapTarget),
                      child: content,
                    ),
                  ),
                ),
              ),
            ),
            // Hidden, not removed, while it does nothing: the text must not
            // move when multi-select starts.
            Visibility.maintain(
              visible: onToggleCollapse != null,
              child: IconButton(
                onPressed: onToggleCollapse,
                tooltip: collapsed
                    ? material.collapsedIconTapHint
                    : material.expandedIconTapHint,
                constraints: const BoxConstraints.tightFor(
                    width: NyanSpacing.minTapTarget,
                    height: NyanSpacing.minTapTarget),
                icon: Icon(
                  collapsed ? NyanIcons.chevronDown : NyanIcons.chevronUp,
                  size: NyanSpacing.space20,
                  color: nyan.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
