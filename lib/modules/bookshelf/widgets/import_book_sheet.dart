import 'package:flutter/material.dart';

import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/nyan_action_sheet_row.dart';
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
                fontSize: NyanTypography.heading,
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
            NyanActionSheetRows(
              children: [
                for (final (icon, title, subtitle, onTap) in ways)
                  NyanActionSheetRow(
                    icon: icon,
                    title: title,
                    subtitle: subtitle,
                    onTap: onTap!,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
