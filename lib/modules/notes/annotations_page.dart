import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/theme/nyan_radius.dart';
import '../../core/theme/nyan_spacing.dart';
import '../../core/theme/nyan_typography.dart';
import '../../core/ui/components/components.dart';
import '../../core/ui/nyan_icons.dart';
import '../../core/ui/nyan_theme_context.dart';
import '../../l10n/app_localizations.dart';

/// What the highlights page and the bookmarks page have in common: a header
/// and below it one of loading, failed, empty, or a list parted by days.
class AnnotationsPage<T> extends StatelessWidget {
  const AnnotationsPage({
    super.key,
    required this.title,
    required this.countLabel,
    required this.bookTitle,
    required this.items,
    required this.isLoading,
    required this.errorTitle,
    required this.onRetry,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyDescription,
    required this.emptyHint,
    required this.hint,
    required this.idOf,
    required this.createdAtOf,
    required this.onDelete,
    required this.cardOf,
    this.action,
  });

  final String title;
  final String countLabel;
  final String bookTitle;
  final List<T> items;
  final bool isLoading;

  /// Null while nothing has failed.
  final String? errorTitle;
  final VoidCallback onRetry;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyDescription;
  final String emptyHint;

  /// How to use the cards; above the first one.
  final String hint;
  final String Function(T item) idOf;
  final DateTime? Function(T item) createdAtOf;
  final ValueChanged<T> onDelete;
  final Widget Function(T item) cardOf;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final book = AppLocalizations.of(context)!.notesBookSubtitle(bookTitle);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            NyanPageHeader(
              title: title,
              // No count before the read is through or when it has failed: "0"
              // would say that the notes are gone.
              subtitle: isLoading || errorTitle != null
                  ? book
                  : '$countLabel · $book',
              action: items.isEmpty ? null : action,
            ),
            Expanded(child: _buildBody(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final nyan = context.nyanTheme;
    if (isLoading) {
      return Center(child: CircularProgressIndicator(color: nyan.primary));
    }
    if (errorTitle case final errorTitle?) {
      return _Message(
        icon: NyanIcons.error,
        title: errorTitle,
        description: loc.failedToLoadHint,
        // As wide as its words, not as the page.
        action: IntrinsicWidth(
          child: NyanPrimaryButton(label: loc.retry, onPressed: onRetry),
        ),
      );
    }
    final small = TextStyle(
      fontFamily: NyanTypography.uiFontFamily,
      fontSize: NyanTypography.small,
      height: 1.5,
      color: nyan.textSecondary,
    );
    if (items.isEmpty) {
      return _Message(
        icon: emptyIcon,
        title: emptyTitle,
        description: emptyDescription,
        action: Text(emptyHint, textAlign: TextAlign.center, style: small),
      );
    }

    final days = [for (final item in items) _dayOf(item, loc)];
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
          NyanSpacing.space16, 0, NyanSpacing.space16, NyanSpacing.space24),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Column(
          key: ValueKey(idOf(item)),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (index == 0) Text(hint, style: small),
            if (index == 0 || days[index] != days[index - 1])
              Padding(
                padding: const EdgeInsets.only(
                    top: NyanSpacing.space16, bottom: NyanSpacing.space8),
                child: Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    days[index],
                    style: small.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
              )
            else
              const SizedBox(height: NyanSpacing.space8),
            _SwipeToDelete(
              id: idOf(item),
              onDelete: () => onDelete(item),
              child: cardOf(item),
            ),
          ],
        );
      },
    );
  }

  String _dayOf(T item, AppLocalizations loc) {
    final date = createdAtOf(item);
    if (date == null) return loc.timeEarlier;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${date.year}.${two(date.month)}.${two(date.day)}';
  }
}

class _SwipeToDelete extends StatelessWidget {
  const _SwipeToDelete({
    required this.id,
    required this.onDelete,
    required this.child,
  });

  final String id;
  final VoidCallback onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final nyan = context.nyanTheme;
    final dark = nyan.brightness == Brightness.dark;
    return Semantics(
      // Or the first card is read out as one with the hint and the day.
      container: true,
      // A screen reader cannot swipe a card away.
      customSemanticsActions: {
        CustomSemanticsAction(label: loc.delete): onDelete,
      },
      child: Dismissible(
        key: ValueKey(id),
        direction: DismissDirection.endToStart,
        dismissThresholds: const {DismissDirection.endToStart: 0.34},
        onDismissed: (_) => onDelete(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: NyanSpacing.space20),
          decoration: BoxDecoration(
            // The dark error fill is brown, which the dark theme has none of.
            color: dark ? nyan.surfaceRaised : nyan.errorBackgroundColor,
            borderRadius: BorderRadius.circular(NyanRadius.cardNested),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: NyanSpacing.space4,
            children: [
              Icon(NyanIcons.delete,
                  size: 20, color: nyan.errorPrimaryTextColor),
              Text(
                loc.delete,
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.label,
                  fontWeight: FontWeight.w500,
                  color: nyan.errorPrimaryTextColor,
                ),
              ),
            ],
          ),
        ),
        child: child,
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    // Scrolls where large text does not fit.
    return Align(
      alignment: const Alignment(0, -0.24),
      child: SingleChildScrollView(
        child: NyanEmptyState(
          contentMaxWidth: 280,
          icon: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                  nyan.primary.withValues(alpha: 0.08), nyan.surface),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 36, color: nyan.primary),
          ),
          title: title,
          titleStyle: TextStyle(
            fontFamily: NyanTypography.uiFontFamily,
            fontSize: NyanTypography.heading,
            fontWeight: FontWeight.w600,
            height: 1.3,
            color: nyan.textPrimary,
          ),
          description: description,
          descriptionStyle: TextStyle(
            fontFamily: NyanTypography.uiFontFamily,
            fontSize: NyanTypography.row,
            height: 1.5,
            color: nyan.textSecondary,
          ),
          actionSpacing: NyanSpacing.space12,
          action: action,
        ),
      ),
    );
  }
}
