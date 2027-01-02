import 'package:flutter/material.dart';

import '../../core/ui/components/components.dart';
import '../../core/ui/nyan_icons.dart';
import '../../l10n/app_localizations.dart';

/// Shown by the shelf, the highlights page and the bookmarks page when the DB
/// read itself failed, so a failure never masquerades as an empty state.
class AnnotationsLoadError extends StatelessWidget {
  const AnnotationsLoadError({
    super.key,
    required this.title,
    required this.onRetry,
  });

  final String title;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return NyanPageMessage(
      icon: NyanIcons.error,
      title: title,
      description: loc.failedToLoadHint,
      // As wide as its words, not as the page.
      action: IntrinsicWidth(
        child: NyanPrimaryButton(label: loc.retry, onPressed: onRetry),
      ),
    );
  }
}
