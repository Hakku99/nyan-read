import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nyan_read/core/theme/nyan_radius.dart';
import 'package:nyan_read/core/theme/nyan_shadows.dart';
import 'package:nyan_read/core/theme/nyan_spacing.dart';
import 'package:nyan_read/core/theme/nyan_typography.dart';
import 'package:nyan_read/core/ui/components/nyan_floating.dart';
import 'package:nyan_read/core/ui/nyan_icons.dart';
import 'package:nyan_read/core/ui/nyan_theme_context.dart';
import '../../../core/models/highlight.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../core/utils/text_search_launcher.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/nyan_colors.dart';

/// Floating menu over selected text: the five pens, then copy and search.
class TextSelectionMenu extends StatelessWidget {
  final String selectedText;
  final Offset position;
  final Function(String colorCode) onHighlight;
  final VoidCallback onCopy;
  final VoidCallback onSearch;
  final VoidCallback onDismiss;

  const TextSelectionMenu({
    super.key,
    required this.selectedText,
    required this.position,
    required this.onHighlight,
    required this.onCopy,
    required this.onSearch,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) => NyanFloating(builder: _buildMenu);

  Widget _buildMenu(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    final radius = BorderRadius.circular(NyanRadius.paperDialog);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: NyanShadows.lightCard(nyan),
      ),
      child: Material(
        color: nyan.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: nyan.floatingEdge),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: NyanSpacing.space8, vertical: NyanSpacing.space4),
          // One row, to cover as little of the text as it can; a narrow screen
          // or large print takes a second one.
          child: Wrap(
            children: [
              for (final code in HighlightColors.all)
                HighlightSwatch(
                  colorCode: code,
                  onTap: () => onHighlight(code),
                ),
              _ActionButton(
                icon: NyanIcons.copy,
                label: loc.selectionCopy,
                onTap: () {
                  Clipboard.setData(ClipboardData(text: selectedText));
                  onCopy();
                },
              ),
              _ActionButton(
                icon: NyanIcons.search,
                label: loc.selectionSearch,
                onTap: onSearch,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = context.nyanTheme.textPrimary;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(NyanRadius.paperControl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: NyanSpacing.minTapTarget,
              minHeight: NyanSpacing.minTapTarget,
            ),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: NyanSpacing.space4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(height: NyanSpacing.space4),
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      fontSize: NyanTypography.small,
                      fontWeight: FontWeight.w500,
                      height: 1.0,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One of the five pens, in the colour it is stored as. The selection menu and
/// the note dialog share it.
class HighlightSwatch extends StatelessWidget {
  const HighlightSwatch({
    super.key,
    required this.colorCode,
    required this.onTap,
    this.selected = false,
  });

  final String colorCode;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: highlightColorLabel(AppLocalizations.of(context)!, colorCode),
      child: InkResponse(
        onTap: onTap,
        radius: NyanSpacing.minTapTarget / 2,
        child: SizedBox.square(
          dimension: NyanSpacing.minTapTarget,
          child: Center(
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: parseHighlightColor(colorCode),
                shape: BoxShape.circle,
                // Only to round off the pen; its colour is what shows it.
                border: Border.all(
                  color: selected
                      ? nyan.primaryDeep
                      : nyan.textPrimary.withValues(alpha: 0.14),
                  width: selected ? 1.5 : 1,
                ),
              ),
              // Dark on every pen, in light and dark alike.
              child: selected
                  ? const Icon(NyanIcons.check,
                      size: 16, color: NyanColors.paperLightText)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// What a screen reader calls a highlight colour.
String highlightColorLabel(AppLocalizations loc, String colorCode) =>
    switch (colorCode) {
      HighlightColors.green => loc.highlightGreen,
      HighlightColors.blue => loc.highlightBlue,
      HighlightColors.pink => loc.highlightPink,
      HighlightColors.orange => loc.highlightOrange,
      _ => loc.highlightYellow,
    };

Color parseHighlightColor(String colorCode) {
  final value = int.tryParse(colorCode.replaceFirst('#', ''), radix: 16);
  return value == null
      ? NyanColors.highlightYellow
      : Color(value).withValues(alpha: 1);
}

/// A pen's mark on the page. Light ink on dark paper loses too much contrast
/// under the full mark (4.5:1, AGENTS.md §4.2.1).
Color highlightFill(String colorCode, {required bool onDark}) =>
    parseHighlightColor(colorCode).withValues(alpha: onDark ? 0.3 : 0.4);

/// The line under a mark on sepia paper, where the pens are about as light as
/// the page itself.
Color highlightLine(String colorCode) => Color.lerp(
    parseHighlightColor(colorCode), NyanColors.paperLightText, 0.75)!;

/// Looks the selection up in the browser.
Future<void> searchSelectionInBrowser(
    BuildContext context, String query) async {
  var opened = false;
  try {
    opened = await TextSearchLauncher.search(query);
  } catch (e) {
    // The query is book text; log only the failure type (§2.2.4).
    debugPrint('Selection search failed (${e.runtimeType})');
  }
  if (opened) return;
  // Fallback: copy the search link so the user can paste it themselves.
  await Clipboard.setData(
      ClipboardData(text: TextSearchLauncher.fallbackUrl(query).toString()));
  if (!context.mounted) return;
  SnackBarUtils.show(
      context, AppLocalizations.of(context)!.couldNotOpenBrowserSearchCopied,
      tone: NyanSnackTone.error);
}

/// Puts [TextSelectionMenu] above the selection, or below it where there is no
/// room, and always on the screen.
class PositionedSelectionMenu extends StatelessWidget {
  final TextSelectionToolbarAnchors anchors;
  final Widget child;

  const PositionedSelectionMenu({
    super.key,
    required this.anchors,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => CustomSingleChildLayout(
        delegate: _SelectionMenuLayout(anchors, MediaQuery.paddingOf(context)),
        child: child,
      );
}

class _SelectionMenuLayout extends SingleChildLayoutDelegate {
  const _SelectionMenuLayout(this.anchors, this.insets);

  final TextSelectionToolbarAnchors anchors;
  final EdgeInsets insets;

  static const double _margin = NyanSpacing.space8;

  /// The drag handles hang below the text.
  static const double _handles = 24;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final top = insets.top + _margin;
    final above = anchors.primaryAnchor.dy - childSize.height - _margin;
    final below =
        (anchors.secondaryAnchor ?? anchors.primaryAnchor).dy + _handles;
    final maxLeft = math.max(_margin, size.width - childSize.width - _margin);
    final maxTop =
        math.max(top, size.height - insets.bottom - childSize.height - _margin);
    return Offset(
      (anchors.primaryAnchor.dx - childSize.width / 2).clamp(_margin, maxLeft),
      (above >= top ? above : below).clamp(top, maxTop),
    );
  }

  @override
  bool shouldRelayout(_SelectionMenuLayout old) =>
      old.anchors != anchors || old.insets != insets;
}
