import 'package:flutter/material.dart';

import '../../theme/nyan_radius.dart';
import '../../theme/nyan_shadows.dart';
import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_icons.dart';
import '../nyan_theme_context.dart';

/// A few words out of a book, kept as a highlight or as a bookmark.
class NyanExcerptCard extends StatelessWidget {
  const NyanExcerptCard({
    super.key,
    required this.label,
    required this.excerpt,
    this.penColor,
    this.penLabel,
    this.note,
    this.noteLabel,
    this.onTap,
    this.onEdit,
    this.editLabel,
  });

  /// Where it is or what it is called, above the words.
  final String label;
  final String excerpt;

  /// Pen of a highlight; a bookmark has none and shows its sign instead.
  final Color? penColor;

  /// The pen in words, for screen readers.
  final String? penLabel;
  final String? note;
  final String? noteLabel;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final String? editLabel;

  static String _oneLine(String text) =>
      text.replaceAll(RegExp(r'\s+'), ' ').trim();

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final note = _oneLine(this.note ?? '');
    TextStyle style(double size, Color color) => TextStyle(
          fontFamily: NyanTypography.uiFontFamily,
          fontSize: size,
          height: 1.5,
          color: color,
        );

    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(right: onEdit == null ? 0 : 28),
          child: Text(
            label,
            semanticsLabel: penLabel == null ? null : '$penLabel, $label',
            style: style(NyanTypography.small, nyan.textSecondary),
          ),
        ),
        const SizedBox(height: NyanSpacing.space4),
        Text(
          _oneLine(excerpt),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: style(NyanTypography.row, nyan.textPrimary),
        ),
        if (note.isNotEmpty) ...[
          const SizedBox(height: NyanSpacing.space8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: NyanSpacing.space8,
            children: [
              if (noteLabel != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: NyanSpacing.space8),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                        nyan.primary.withValues(alpha: 0.10),
                        nyan.surfaceMuted),
                    borderRadius: BorderRadius.circular(NyanRadius.chip),
                  ),
                  child: Text(noteLabel!,
                      style: style(NyanTypography.small, nyan.primaryDeep)),
                ),
              Expanded(
                child: Text(
                  note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: style(NyanTypography.label, nyan.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(NyanRadius.cardNested),
        boxShadow: NyanShadows.onPage(nyan),
      ),
      child: Material(
        color: nyan.surface,
        borderRadius: BorderRadius.circular(NyanRadius.cardNested),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onEdit,
          child: Stack(children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(width: NyanSpacing.space16),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: NyanSpacing.space12),
                    child: penColor == null
                        ? Align(
                            alignment: Alignment.topCenter,
                            child: Icon(NyanIcons.bookmark,
                                size: 16, color: nyan.primary),
                          )
                        : Container(
                            width: 3,
                            decoration: BoxDecoration(
                              color: penColor,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                  ),
                  const SizedBox(width: NyanSpacing.space12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, NyanSpacing.space12,
                          NyanSpacing.space16, NyanSpacing.space12),
                      child: words,
                    ),
                  ),
                ],
              ),
            ),
            // Beside the label, so that the words keep the full width.
            if (onEdit != null)
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  onPressed: onEdit,
                  tooltip: editLabel,
                  constraints: const BoxConstraints.tightFor(
                    width: NyanSpacing.minTapTarget,
                    height: NyanSpacing.minTapTarget,
                  ),
                  icon: Icon(NyanIcons.editNote,
                      size: 18, color: nyan.textSecondary),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
