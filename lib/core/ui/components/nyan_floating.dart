import 'package:flutter/material.dart';

import '../../theme/nyan_colors.dart';
import '../../theme/theme_presets.dart';
import '../nyan_theme_context.dart';

/// Puts [builder] on the layer above the page (AGENTS.md §4.3): below it,
/// `surface` is the raised paper and what used to be on the page still works.
///
/// The old look has no such layer and is left alone.
class NyanFloating extends StatelessWidget {
  const NyanFloating({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Theme(
      data: nyan.paper ? floatingThemeData(nyan) : Theme.of(context),
      child: Builder(builder: builder),
    );
  }
}

/// Puts a page on the look of AGENTS.md §4, on the paper that fits the app's
/// light or dark theme. Goes away once every page has moved over.
class NyanPaperPage extends StatelessWidget {
  const NyanPaperPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
        data: readerThemeData(
            context.nyanTheme.brightness == Brightness.dark
                ? NyanColors.paperDark
                : NyanColors.paperLight),
        child: child,
      );
}
