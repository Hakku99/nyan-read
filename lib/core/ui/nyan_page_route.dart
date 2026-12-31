import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme_presets.dart';

/// Shows [child] in [theme], system bar icons included.
class NyanThemeScope extends StatelessWidget {
  const NyanThemeScope({super.key, required this.theme, required this.child});

  final ThemeData theme;
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
        data: theme,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: nyanSystemOverlayStyle(theme.brightness),
          child: child,
        ),
      );
}

/// A page that keeps the look of the page it was opened from. A plain route is
/// built under the app theme, which flashes a light page at someone reading on
/// a dark canvas.
Route<T> nyanPageRoute<T>(BuildContext context, WidgetBuilder builder) {
  final app = Theme.of(Navigator.of(context).context);
  final theme = Theme.of(context);
  return MaterialPageRoute<T>(
    builder: identical(theme, app)
        ? builder
        : (_) => NyanThemeScope(theme: theme, child: Builder(builder: builder)),
  );
}
