import 'package:flutter/material.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

import '../../theme/nyan_radius.dart';
import '../../theme/nyan_spacing.dart';
import '../../theme/nyan_typography.dart';
import '../nyan_icons.dart';
import '../nyan_theme_context.dart';

/// Search-field clear button glyph: 22px circle, 12px close icon.
/// Source: `components/primitives/SearchField.jsx` clear `<button>`.
const double _kClearGlyphSize = 22.0;
const double _kClearIconSize = 12.0;

/// The search box of the shelf search and the in-book search.
class NyanSearchField extends StatefulWidget {
  const NyanSearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final ValueChanged<String> onSubmitted;

  @override
  State<NyanSearchField> createState() => _NyanSearchFieldState();
}

class _NyanSearchFieldState extends State<NyanSearchField> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChange);
    super.dispose();
  }

  void _onFocusChange() {
    setState(() => _focused = widget.focusNode.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final fontSize = nyan.paper ? NyanTypography.row : 15.0;
    final hasText = widget.controller.text.isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      height: 44,
      decoration: BoxDecoration(
        color: nyan.paper ? nyan.surfaceRaised : nyan.surface,
        borderRadius: BorderRadius.circular(
            nyan.paper ? NyanRadius.paperControl : NyanRadius.control),
        border: Border.all(
          color: _focused
              ? nyan.primary.withValues(alpha: nyan.paper ? 0.4 : 1)
              : nyan.paper
                  ? nyan.floatingEdge
                  : nyan.divider.withValues(alpha: 0.50),
          width: 1.5,
        ),
        boxShadow: _focused && !nyan.paper
            ? [
                BoxShadow(
                  color: nyan.primary.withValues(alpha: 0.12),
                  blurRadius: 0,
                  spreadRadius: 3,
                ),
              ]
            : const [],
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(
            NyanIcons.search,
            size: 18,
            color: hasText ? nyan.primary : nyan.textMuted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              style: TextStyle(
                fontFamily: NyanTypography.uiFontFamily,
                fontSize: fontSize,
                fontWeight: FontWeight.w400,
                height: 1.0,
                color: nyan.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w400,
                  height: 1.0,
                  color: nyan.textMuted,
                ),
                // All border variants must be none — focusedBorder overrides border
                // when focused and defaults to the theme primary outline otherwise.
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                // The box around it is the field.
                filled: nyan.paper ? false : null,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: widget.onSubmitted,
            ),
          ),
          if (hasText)
            // 22pt glyph centred in a 44pt hit box (§4.4).
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.controller.clear(),
              child: SizedBox(
                width: NyanSpacing.minTapTarget,
                height: NyanSpacing.minTapTarget,
                child: Center(
                  child: Container(
                    width: _kClearGlyphSize,
                    height: _kClearGlyphSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: nyan.paper
                          ? nyan.textSecondary
                          : nyan.textPrimary.withValues(alpha: 0.12),
                    ),
                    child: Icon(
                      NyanIcons.close,
                      size: _kClearIconSize,
                      color: nyan.surface,
                      semanticLabel: AppLocalizations.of(context)?.clearText,
                    ),
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}
