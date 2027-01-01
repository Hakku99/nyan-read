import 'package:flutter/material.dart';

import '../../../core/theme/nyan_radius.dart';
import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/nyan_one_paper_sheet.dart';
import '../../../core/ui/nyan_icons.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../../../l10n/app_localizations.dart';

class ImportBookSheet extends StatelessWidget {
  const ImportBookSheet({
    super.key,
    required this.shelfLabel,
    required this.onImportFiles,
    this.onImportFolder,
    this.onRescanFolders,
    this.folderCount = 0,
  });

  /// The shelf the books go to.
  final String shelfLabel;
  final VoidCallback onImportFiles;

  /// Library-folder import (Android tree grants); row hidden when null
  /// (non-Android platforms).
  final VoidCallback? onImportFolder;

  /// Looks for new books in the [folderCount] folders this shelf came from;
  /// row hidden when null.
  final VoidCallback? onRescanFolders;
  final int folderCount;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final nyan = context.nyanTheme;
    final ways = [
      (NyanIcons.file, loc.importFiles, loc.importFilesSubtitle, onImportFiles),
      (
        NyanIcons.books,
        loc.addLibraryFolder,
        loc.addLibraryFolderSubtitle,
        onImportFolder
      ),
      (
        NyanIcons.refresh,
        loc.rescanLibraryFolders,
        loc.rescanLibraryFoldersSubtitle(folderCount),
        onRescanFolders
      ),
    ].where((way) => way.$4 != null);

    return NyanOnePaperSheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(NyanSpacing.space20,
            NyanSpacing.space12, NyanSpacing.space20, NyanSpacing.space20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              loc.importBooksTitle,
              style: TextStyle(
                fontFamily: NyanTypography.uiFontFamily,
                fontSize: NyanTypography.section,
                fontWeight: FontWeight.w600,
                height: 1.3,
                color: nyan.textPrimary,
              ),
            ),
            const SizedBox(height: NyanSpacing.space4),
            Text(
              loc.importBooksTo(shelfLabel),
              style: TextStyle(
                fontFamily: NyanTypography.uiFontFamily,
                fontSize: NyanTypography.label,
                height: 1.5,
                color: nyan.textSecondary,
              ),
            ),
            const SizedBox(height: NyanSpacing.space12),
            Material(
              color: nyan.surfaceMuted,
              borderRadius: BorderRadius.circular(NyanRadius.paperControl),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (icon, title, subtitle, onTap) in ways)
                    _WayRow(
                      icon: icon,
                      title: title,
                      subtitle: subtitle,
                      onTap: onTap!,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WayRow extends StatelessWidget {
  const _WayRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(NyanSpacing.space12),
        child: Row(
          spacing: NyanSpacing.space12,
          children: [
            Icon(icon, size: 22, color: nyan.textPrimary),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      fontSize: NyanTypography.body,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                      color: nyan.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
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
          ],
        ),
      ),
    );
  }
}
