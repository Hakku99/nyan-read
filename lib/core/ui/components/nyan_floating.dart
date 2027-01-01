import 'package:flutter/material.dart';

import '../../theme/theme_presets.dart';
import '../nyan_theme_context.dart';

/// Puts [builder] on the layer above the page (AGENTS.md §4.3): below it,
/// `surface` is the raised paper and what used to be on the page still works.
///
/// The old look has no such layer and is left alone.
class NyanFloating extends StatelessWidget {
  const NyanFloating({super.key, this.raised = true, required this.builder});

  /// False while the same widget lies on the page, like a closed dock.
  final bool raised;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Theme(
      data: raised && nyan.paper
          ? floatingThemeData(nyan)
          : Theme.of(context),
      child: Builder(builder: builder),
    );
  }
}
