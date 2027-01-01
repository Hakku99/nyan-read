import 'package:flutter/material.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

import '../../../core/models/highlight.dart';
import '../../../core/theme/nyan_colors.dart';
import '../../../core/theme/nyan_radius.dart';
import '../../../core/theme/nyan_shadows.dart';
import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/theme/theme_presets.dart';
import '../../../core/ui/components/nyan_confirm_dialog.dart';
import '../../../core/ui/components/nyan_floating.dart';
import '../../../core/ui/components/nyan_overlay_style.dart';
import '../../../core/ui/components/nyan_primary_button.dart';
import '../../../core/ui/nyan_theme_context.dart';
import 'text_selection_menu.dart' show HighlightSwatch, parseHighlightColor;

/// Dialog for adding or editing a note on a highlight.
class HighlightNoteDialog extends StatefulWidget {
  const HighlightNoteDialog({
    super.key,
    this.highlight,
    this.initialNote,
    required this.onSave,
    this.onDelete,
  });

  final Highlight? highlight;
  final String? initialNote;
  final Function(String? note, String? colorCode) onSave;
  final VoidCallback? onDelete;

  @override
  State<HighlightNoteDialog> createState() => _HighlightNoteDialogState();
}

class _HighlightNoteDialogState extends State<HighlightNoteDialog> {
  late final String _savedNote =
      widget.initialNote ?? widget.highlight?.note ?? '';
  late final String _savedColor =
      widget.highlight?.colorCode ?? HighlightColors.yellow;
  late final _controller = TextEditingController(text: _savedNote);
  late String _colorCode = _savedColor;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _changed =>
      _controller.text.trim() != _savedNote.trim() || _colorCode != _savedColor;

  void _handleSave() {
    // Empty string (not null) tells updateHighlight to clear the stored note.
    widget.onSave(_controller.text.trim(), _colorCode);
    Navigator.of(context).pop();
  }

  Future<void> _handleDelete() async {
    final loc = AppLocalizations.of(context)!;
    final delete = await showNyanConfirmDialog(
      context,
      title: loc.deleteHighlightTitle,
      description: loc.deleteHighlightBody,
      confirmLabel: loc.delete,
      cancelLabel: loc.cancel,
      tone: NyanConfirmTone.danger,
    );
    if (delete != true || !mounted) return;
    widget.onDelete?.call();
    Navigator.of(context).pop();
  }

  /// Back, a tap outside and Cancel with something unsaved.
  Future<void> _confirmDiscard() async {
    final loc = AppLocalizations.of(context)!;
    final discard = await showNyanConfirmDialog(
      context,
      title: loc.discardChangesTitle,
      description: loc.discardChangesBody,
      confirmLabel: loc.discardChanges,
      cancelLabel: loc.keepEditing,
      tone: NyanConfirmTone.danger,
    );
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final nyan = context.nyanTheme;
    final excerpt = widget.highlight?.selectedText.trim() ?? '';

    final dialog = Dialog(
      insetPadding: const EdgeInsets.all(NyanSpacing.space20),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        decoration: BoxDecoration(
          color: nyan.surface,
          borderRadius: BorderRadius.circular(NyanRadius.paperDialog),
          border: Border.all(color: nyan.floatingEdge),
          boxShadow: NyanShadows.lightCard(nyan),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(NyanSpacing.space20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints:
                    const BoxConstraints(minHeight: NyanSpacing.minTapTarget),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        loc.editNote,
                        style: TextStyle(
                          fontFamily: NyanTypography.uiFontFamily,
                          fontSize: NyanTypography.section,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                          color: nyan.textPrimary,
                        ),
                      ),
                    ),
                    if (widget.onDelete != null)
                      IconButton(
                        tooltip: loc.deleteHighlight,
                        onPressed: _handleDelete,
                        constraints: const BoxConstraints.tightFor(
                          width: NyanSpacing.minTapTarget,
                          height: NyanSpacing.minTapTarget,
                        ),
                        icon: Icon(NyanIcons.delete,
                            size: 20, color: nyan.errorPrimaryTextColor),
                      ),
                  ],
                ),
              ),
              if (excerpt.isNotEmpty) ...[
                const SizedBox(height: NyanSpacing.space8),
                _Excerpt(text: excerpt, color: parseHighlightColor(_colorCode)),
              ],
              const SizedBox(height: NyanSpacing.space8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final code in HighlightColors.all)
                    HighlightSwatch(
                      colorCode: code,
                      selected: code == _colorCode,
                      onTap: () => setState(() => _colorCode = code),
                    ),
                ],
              ),
              const SizedBox(height: NyanSpacing.space8),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                minLines: 3,
                maxLines: 5,
                scrollPadding: const EdgeInsets.only(bottom: 120),
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.body,
                  height: 1.5,
                  color: nyan.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: loc.addNoteHint,
                  hintStyle: TextStyle(color: nyan.textSecondary),
                ),
              ),
              const SizedBox(height: NyanSpacing.space16),
              Row(
                children: [
                  Expanded(
                    child: NyanPrimaryButton(
                      label: loc.cancel,
                      onPressed: () => Navigator.of(context).maybePop(),
                      variant: NyanPrimaryButtonVariant.ghost,
                    ),
                  ),
                  const SizedBox(width: NyanSpacing.space12),
                  Expanded(
                    child: NyanPrimaryButton(
                      label: loc.save,
                      onPressed: _handleSave,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, child) => PopScope(
        canPop: !_changed,
        onPopInvokedWithResult: (didPop, _) async {
          if (!didPop) await _confirmDiscard();
        },
        child: child!,
      ),
      child: dialog,
    );
  }
}

/// The highlighted words, beside a bar in the pen's colour.
class _Excerpt extends StatelessWidget {
  const _Excerpt({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Container(
      padding: const EdgeInsets.all(NyanSpacing.space12),
      decoration: BoxDecoration(
        color: nyan.surfaceMuted,
        borderRadius: BorderRadius.circular(NyanRadius.paperControl),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: NyanSpacing.space4,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(NyanSpacing.space4 / 2),
              ),
            ),
            const SizedBox(width: NyanSpacing.space12),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.label,
                  height: 1.5,
                  color: nyan.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows a dialog to add or edit a note.
///
/// The notes page, which still has the old look, opens it too; there it takes
/// the standard paper of the same brightness.
Future<void> showHighlightNoteDialog(
  BuildContext context, {
  Highlight? highlight,
  String? initialNote,
  required Function(String? note, String? colorCode) onSave,
  VoidCallback? onDelete,
}) async {
  final dialog = NyanFloating(
    builder: (_) => HighlightNoteDialog(
      highlight: highlight,
      initialNote: initialNote,
      onSave: onSave,
      onDelete: onDelete,
    ),
  );
  final nyan = context.nyanTheme;
  await showDialog<void>(
    context: context,
    barrierColor: NyanOverlayStyle.modalBarrierColor(context),
    builder: (_) => nyan.paper
        ? dialog
        : Theme(
            data: readerThemeData(nyan.brightness == Brightness.dark
                ? NyanColors.paperDark
                : NyanColors.paperLight),
            child: dialog,
          ),
  );
}
