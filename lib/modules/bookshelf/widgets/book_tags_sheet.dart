import 'package:flutter/material.dart';

import '../../../core/theme/nyan_radius.dart';
import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/nyan_one_paper_sheet.dart';
import '../../../core/ui/components/nyan_pill_button.dart';
import '../../../core/ui/components/nyan_primary_button.dart';
import '../../../core/ui/nyan_sheet.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../../../l10n/app_localizations.dart';

/// Lets the user tick tags. [selected] are the tags every edited book already
/// has. Returns the ticked set, or null when dismissed.
Future<Set<String>?> showBookTagsSheet({
  required BuildContext context,
  required List<String> known,
  required Set<String> selected,
}) =>
    showNyanSheet<Set<String>>(
      context: context,
      builder: (_) => _BookTagsSheet(known: known, selected: selected),
    );

class _BookTagsSheet extends StatefulWidget {
  const _BookTagsSheet({required this.known, required this.selected});

  final List<String> known;
  final Set<String> selected;

  @override
  State<_BookTagsSheet> createState() => _BookTagsSheetState();
}

class _BookTagsSheetState extends State<_BookTagsSheet> {
  static const _maxTagLength = 24;

  final _input = TextEditingController();
  late final List<String> _known = [...widget.known];
  late final Set<String> _selected = {...widget.selected};

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _addTyped() {
    final tag = _input.text.trim();
    if (tag.isEmpty) return;
    setState(() {
      if (!_known.contains(tag)) _known.add(tag);
      _selected.add(tag);
      _input.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: NyanOnePaperSheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            NyanSpacing.space20,
            NyanSpacing.space12,
            NyanSpacing.space20,
            NyanSpacing.space20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                loc.bookTags,
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  // The details page still shows this sheet on the old look.
                  fontSize: nyan.paper ? NyanTypography.section : 18,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  letterSpacing: -0.1,
                  color: nyan.textPrimary,
                ),
              ),
              const SizedBox(height: NyanSpacing.space12),
              if (_known.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: NyanSpacing.space8,
                      children: [
                        for (final tag in _known)
                          IntrinsicWidth(
                            child: NyanPillButton(
                              label: tag,
                              selected: _selected.contains(tag),
                              onPressed: () => setState(() {
                                if (!_selected.remove(tag)) _selected.add(tag);
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: NyanSpacing.space8),
              TextField(
                controller: _input,
                maxLength: _maxTagLength,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addTyped(),
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.body,
                  color: nyan.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: loc.bookTagsNewHint,
                  hintStyle: TextStyle(color: nyan.textMuted),
                  counterText: '',
                  filled: true,
                  fillColor: nyan.surfaceMuted,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(nyan.paper
                        ? NyanRadius.paperControl
                        : NyanRadius.cardNested),
                    borderSide: nyan.paper
                        ? BorderSide(color: nyan.borderColor)
                        : BorderSide.none,
                  ),
                  enabledBorder: nyan.paper
                      ? OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(NyanRadius.paperControl),
                          borderSide: BorderSide(color: nyan.borderColor),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: NyanSpacing.space16),
              NyanPrimaryButton(
                label: loc.save,
                expanded: true,
                onPressed: () {
                  _addTyped(); // Text typed but not submitted still counts.
                  Navigator.of(context).pop(_selected);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
