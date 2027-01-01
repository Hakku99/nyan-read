import 'package:flutter/material.dart';

import '../../../core/services/bookshelf_preferences_service.dart';
import '../../../core/theme/nyan_radius.dart';
import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/nyan_one_paper_sheet.dart';
import '../../../core/ui/components/segmented_tab_control.dart';
import '../../../core/ui/nyan_icons.dart';
import '../../../core/ui/nyan_sheet.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../../../l10n/app_localizations.dart';

/// Order of the shelf. Changes apply at once through [onChanged] while the
/// sheet stays open.
Future<void> showBookshelfSortSheet({
  required BuildContext context,
  required SortBy currentSortBy,
  required bool currentAscending,
  required void Function(SortBy sortBy, bool isAscending) onChanged,
}) {
  return showNyanSheet(
    context: context,
    builder: (_) => _BookshelfSortSheet(
      initialSortBy: currentSortBy,
      initialAscending: currentAscending,
      onChanged: onChanged,
    ),
  );
}

class _BookshelfSortSheet extends StatefulWidget {
  const _BookshelfSortSheet({
    required this.initialSortBy,
    required this.initialAscending,
    required this.onChanged,
  });

  final SortBy initialSortBy;
  final bool initialAscending;
  final void Function(SortBy sortBy, bool isAscending) onChanged;

  @override
  State<_BookshelfSortSheet> createState() => _BookshelfSortSheetState();
}

class _BookshelfSortSheetState extends State<_BookshelfSortSheet> {
  late SortBy _sortBy = widget.initialSortBy;
  late bool _isAscending = widget.initialAscending;

  static const _fields = [SortBy.recency, SortBy.title, SortBy.importDate];

  void _change({SortBy? sortBy, bool? ascending}) {
    final field = sortBy ?? _sortBy;
    final up = ascending ?? _isAscending;
    if (field == _sortBy && up == _isAscending) return;
    setState(() {
      _sortBy = field;
      _isAscending = up;
    });
    widget.onChanged(field, up);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return NyanOnePaperSheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(NyanSpacing.space20,
            NyanSpacing.space12, NyanSpacing.space20, NyanSpacing.space20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              loc.sortShelfBy,
              style: TextStyle(
                fontFamily: NyanTypography.uiFontFamily,
                fontSize: NyanTypography.section,
                fontWeight: FontWeight.w600,
                height: 1.3,
                color: context.nyanTheme.textPrimary,
              ),
            ),
            const SizedBox(height: NyanSpacing.space12),
            SegmentedTabControl(
              style: SegmentedTabStyle.subtle,
              selectedIndex: _isAscending ? 0 : 1,
              onTabChanged: (index) => _change(ascending: index == 0),
              tabs: [
                SegmentedTab(label: loc.sortOrderAsc),
                SegmentedTab(label: loc.sortOrderDesc),
              ],
            ),
            const SizedBox(height: NyanSpacing.space8),
            for (final field in _fields)
              _FieldRow(
                label: _label(field, loc),
                order: _order(field, _isAscending, loc),
                isSelected: field == _sortBy,
                onTap: () => _change(sortBy: field),
              ),
          ],
        ),
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.label,
    required this.order,
    required this.isSelected,
    required this.onTap,
  });

  final String label;

  /// What the chosen direction means for this field.
  final String order;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: Material(
          color: isSelected
              ? nyan.primary.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(NyanRadius.cardNested),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(NyanSpacing.space12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontFamily: NyanTypography.uiFontFamily,
                            fontSize: NyanTypography.body,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                            height: 1.4,
                            color: isSelected
                                ? nyan.primaryDeep
                                : nyan.textPrimary,
                          ),
                        ),
                        Text(
                          order,
                          style: TextStyle(
                            fontFamily: NyanTypography.uiFontFamily,
                            fontSize: NyanTypography.small,
                            height: 1.4,
                            color: nyan.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Icon(NyanIcons.check, size: 20, color: nyan.primaryDeep),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _label(SortBy field, AppLocalizations loc) => switch (field) {
      SortBy.recency => loc.lastRead,
      SortBy.title => loc.title,
      SortBy.importDate => loc.added,
    };

String _order(SortBy field, bool ascending, AppLocalizations loc) =>
    switch (field) {
      SortBy.recency =>
        ascending ? loc.sortLastReadAscSub : loc.sortLastReadDescSub,
      SortBy.title => ascending ? loc.sortTitleAscSub : loc.sortTitleDescSub,
      SortBy.importDate =>
        ascending ? loc.sortAddedAscSub : loc.sortAddedDescSub,
    };
