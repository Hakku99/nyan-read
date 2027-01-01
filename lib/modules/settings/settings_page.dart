import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nyan_read/core/services/language_manager.dart';
import 'package:nyan_read/l10n/app_localizations.dart';

import '../../core/services/backup_recovery_service.dart';
import '../../core/services/database_service.dart';
import '../../core/services/reader_preferences_service.dart';
import '../../core/services/riverpod_providers.dart';
import '../../core/theme/nyan_colors.dart';
import '../../core/theme/nyan_radius.dart';
import '../../core/theme/nyan_shadows.dart';
import '../../core/theme/nyan_spacing.dart';
import '../../core/theme/nyan_typography.dart';
import '../../core/theme/theme_presets.dart';
import '../../core/ui/components/components.dart';
import '../../core/ui/nyan_icons.dart';
import '../../core/ui/nyan_page_route.dart';
import '../../core/ui/nyan_theme_context.dart';
import '../../core/utils/app_version.dart';
import '../../core/utils/book_source_platform.dart';
import '../../core/utils/export_file_sheet.dart';
import '../../core/utils/snackbar_utils.dart';
import '../bookshelf/bookshelf_view_model_provider.dart';
import '../privacy/privacy_lock_service.dart';
import 'privacy_policy_page.dart';

const double _kHPad = NyanSpacing.space16;

// ── Valid reminder interval values (minutes) in picker order ─────────────────
const List<int> _kReminderIntervals = [15, 30, 45, 60, 90];

// ── Loading / dismiss helpers ─────────────────────────────────────────────────

void _showLoadingDialog(
  BuildContext context, {
  required String title,
  required String description,
}) {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: NyanOverlayStyle.modalBarrierColor(context),
    builder: (_) => NyanProgressDialog(title: title, description: description),
  );
}

void _closeDialog(BuildContext context) {
  final nav = Navigator.of(context, rootNavigator: true);
  if (nav.canPop()) nav.pop();
}

// ── Export flow ───────────────────────────────────────────────────────────────

Future<void> _handleExportData(BuildContext context, WidgetRef ref) async {
  final loc = AppLocalizations.of(context)!;
  final backupService = ref.read(backupRecoveryServiceRpProvider);

  // Privacy gate: the export bundles every shelf including private books
  // (excluding them would make restores silently lossy), so exporting while
  // the private shelf is locked must re-prove the PIN first — otherwise
  // Settings → Export → Share walks the private catalogue out in three taps.
  final bool gateRequired;
  try {
    gateRequired = !ref.read(featureManagerRpProvider).isPrivateShelfUnlocked &&
        await ref.read(privacyLockServiceRpProvider).hasPassword() &&
        await backupService.hasPrivateBooks();
  } catch (e) {
    debugPrint('Export privacy gate check failed: ${e.runtimeType}');
    if (context.mounted) {
      SnackBarUtils.show(context, loc.exportFailed, tone: NyanSnackTone.error);
    }
    return;
  }
  if (gateRequired) {
    if (!context.mounted) return;
    final verified =
        await ref.read(privacyLockServiceRpProvider).showPinVerify(context);
    if (!verified) return;
  }

  if (!context.mounted) return;
  _showLoadingDialog(
    context,
    title: loc.exportData,
    description: loc.exportDataSubtitle,
  );

  try {
    final exportFilePath = await backupService.exportGlobalUserData();
    if (context.mounted) _closeDialog(context);
    if (!context.mounted) return;
    await showExportFileSheet(
      context,
      path: exportFilePath,
      fileName: 'nyan_read_export.json',
      mimeType: 'application/json',
      title: loc.exportData,
      subtitle: loc.exportDataSheetSubtitle,
    );
  } catch (e) {
    debugPrint('Data export failed: ${e.runtimeType}');
    if (context.mounted) {
      _closeDialog(context);
      SnackBarUtils.show(context, loc.exportFailed,
          tone: NyanSnackTone.error);
    }
  }
}

Future<void> _handleExportLog(BuildContext context, WidgetRef ref) async {
  final loc = AppLocalizations.of(context)!;
  try {
    final path = await ref
        .read(diagnosticLogRpProvider)
        .export(details: 'Nyan Read ${await appVersion()}');
    if (!context.mounted) return;
    await showExportFileSheet(
      context,
      path: path,
      fileName: 'nyan_read_log.txt',
      mimeType: 'text/plain',
      title: loc.diagnosticLog,
      subtitle: loc.diagnosticLogDestination,
    );
  } catch (e) {
    debugPrint('Log export failed: ${e.runtimeType}');
    if (!context.mounted) return;
    SnackBarUtils.show(context, loc.exportFailed,
        tone: NyanSnackTone.error);
  }
}

// ── Import flow ───────────────────────────────────────────────────────────────

/// Three tiers (null = picker cancelled, stays silent):
///   - nothing matched a local book → ask the user to import the files first;
///   - matched but nothing written → neutral notice (local progress is newer
///     or the backup has no notes);
///   - written → success, with optional notes for unmatched / private books.
/// Only counts are shown, never titles: backups may include private books.
@visibleForTesting
void showRestoreResult(BuildContext context, RestoreResult? result) {
  if (result == null) return;
  final loc = AppLocalizations.of(context)!;
  // matched == 0 && unmatched == 0: the file had no books at all (wrong JSON).
  if (result.matched == 0 && result.unmatched > 0) {
    SnackBarUtils.show(
      context,
      loc.importNoLocalBooks(result.unmatched),
      tone: NyanSnackTone.skipped,
    );
    return;
  }
  if (result.written == 0) {
    SnackBarUtils.show(
      context,
      loc.importNothingRestored,
      tone: NyanSnackTone.skipped,
    );
    return;
  }
  final notes = [
    if (result.unmatched > 0) loc.importUnmatchedNote(result.unmatched),
    if (result.movedToPrivate > 0) loc.importMovedToPrivateNote,
  ];
  SnackBarUtils.show(
    context,
    loc.importSuccess(result.written),
    description: notes.isEmpty ? null : notes.join(' '),
    tone: NyanSnackTone.success,
  );
}

Future<void> _handleImportData(BuildContext context, WidgetRef ref) async {
  final loc = AppLocalizations.of(context)!;
  // Read before the await: the page may be gone when the restore finishes.
  final shelfVm = ref.read(bookshelfViewModelRpProvider);
  final backupService = ref.read(backupRecoveryServiceRpProvider);
  var dialogOpen = false;
  void closeDialog() {
    if (dialogOpen && context.mounted) _closeDialog(context);
    dialogOpen = false;
  }

  try {
    final backup = await backupService.pickBackup();
    if (backup == null || !context.mounted) return;
    _showLoadingDialog(
      context,
      title: loc.importData,
      description: loc.importDataSubtitle,
    );
    dialogOpen = true;
    var result = await backupService.restoreBackup(backup);
    closeDialog();

    // Only Android grants access to a whole folder.
    String? note;
    while (Platform.isAndroid && context.mounted) {
      final missing = (await backupService.missingBooks(backup)).length;
      if (missing == 0 || !context.mounted) break;
      final choose = await showNyanConfirmDialog(
        context,
        title: loc.restoreMissingTitle(missing),
        description: note ?? loc.restoreMissingBody,
        confirmLabel: loc.restoreChooseFolder,
        cancelLabel: loc.restoreSkip,
        barrierDismissible: false,
      );
      if (choose != true || !context.mounted) break;
      final folder = await BookSourcePlatform.pickLibraryFolder();
      if (folder?['uri'] case final String uri when context.mounted) {
        try {
          (result, note) =
              await _restoreFromFolder(context, backupService, backup, result, uri);
        } catch (e) {
          debugPrint('Restoring from a folder failed: ${e.runtimeType}');
          note = loc.libraryFolderUnreadable;
        }
      }
    }

    // The shelf VM is app-lifetime, so is_private changes and fresh progress
    // only show up after an explicit reload.
    if (result.written > 0) unawaited(shelfVm.loadBooks());
    if (!context.mounted) return;
    showRestoreResult(context, result);
  } catch (e) {
    debugPrint('Backup import failed: ${e.runtimeType}');
    closeDialog();
    if (!context.mounted) return;
    SnackBarUtils.show(
      context,
      loc.importFailed,
      tone: NyanSnackTone.error,
    );
  }
}

/// Searches one folder for the books still missing, with progress and a way to
/// stop. The note says what to know before choosing another folder, if any.
Future<(RestoreResult, String?)> _restoreFromFolder(
  BuildContext context,
  BackupRecoveryService service,
  Map<String, dynamic> backup,
  RestoreResult previous,
  String folderUri,
) async {
  final loc = AppLocalizations.of(context)!;
  final navigator = Navigator.of(context, rootNavigator: true);
  final description = ValueNotifier(loc.restoreSearchingBody);
  final cancelled = ValueNotifier(false);
  unawaited(showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: NyanOverlayStyle.modalBarrierColor(context),
    builder: (_) => ListenableBuilder(
      listenable: Listenable.merge([description, cancelled]),
      builder: (_, __) => NyanProgressDialog(
        title: loc.restoreSearching,
        description: description.value,
        cancelLabel: loc.cancel,
        onCancel: cancelled.value ? null : () => cancelled.value = true,
      ),
    ),
  ));
  try {
    final scan = await BookSourcePlatform.listTreeDocuments(folderUri);
    final documents = ((scan['documents'] as List?) ?? const [])
        .whereType<Map<Object?, Object?>>()
        .toList();
    final result = await service.restoreFromFolder(
      backup,
      previous: previous,
      documents: documents,
      isCancelled: () => cancelled.value,
      onProgress: (current) => description.value =
          loc.restoreSearchingProgress(current, documents.length),
    );
    final found = result.written > previous.written;
    return (
      result,
      scan['truncated'] == true
          ? loc.libraryFolderTruncated
          : found
              ? null
              : loc.restoreNoneFound,
    );
  } finally {
    // Not disposed: the closing dialog still listens to both.
    if (navigator.mounted) navigator.pop();
  }
}

// ── Main page ─────────────────────────────────────────────────────────────────

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final themeManager = ref.read(themeManagerRpProvider);
    final featureManager = ref.read(featureManagerRpProvider);
    final languageManager = ref.read(languageManagerRpProvider);
    final reminderService = ref.read(readingReminderRpProvider);
    final readerPrefs = ref.read(readerPreferencesRpProvider);

    return ListenableBuilder(
      listenable: Listenable.merge([
        themeManager,
        featureManager,
        languageManager,
        reminderService,
        readerPrefs,
      ]),
      builder: (context, _) {
        final loc = AppLocalizations.of(context)!;

        return Scaffold(
          // Rows must not slide under the three navigation buttons.
          body: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SafeArea(
                  bottom: false,
                  child: NyanPageHeader(
                    title: loc.settingsTitle,
                    leading: NyanRecessedIconButton(
                      icon: NyanIcons.back,
                      tooltip:
                          MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => context.pop(),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      _kHPad,
                      0,
                      _kHPad,
                      _kHPad,
                    ),
                    children: [
                      // ── Appearance ────────────────────────────────────────
                      NyanSectionHeader(
                        title: loc.appearance,
                        withLeadingDot: true,
                      ),
                      NyanRowGroup(
                        children: [
                          NyanListRow(
                            leadingIcon: NyanIcons.palette,
                            title: loc.themePreset,
                            subtitle: _themeName(themeManager.currentPreset, loc),
                            showChevron: true,
                            onTap: () => _pickTheme(context, themeManager, loc),
                          ),
                          NyanListRow(
                            leadingIcon: NyanIcons.language,
                            title: loc.language,
                            subtitle:
                                _languageNames[languageManager.locale] ??
                                    'English',
                            showChevron: true,
                            onTap: () =>
                                _pickLanguage(context, languageManager, loc),
                          ),
                        ],
                      ),

                      // ── Reading ───────────────────────────────────────────
                      NyanSectionHeader(
                        title: loc.reading,
                        withLeadingDot: true,
                      ),
                      ListenableBuilder(
                        listenable:
                            Listenable.merge([readerPrefs, reminderService]),
                        builder: (context, _) {
                          return NyanRowGroup(
                            children: [
                              // Page Turn Mode — spec: first row in Reading section.
                              NyanListRow(
                                leadingIcon: NyanIcons.book,
                                title: loc.pageTurnMode,
                                subtitle: _pageTurnSubtitle(
                                  readerPrefs.pageTurnMode,
                                  loc,
                                ),
                                showChevron: true,
                                onTap: () => _pickPageTurnMode(
                                  context,
                                  readerPrefs,
                                  loc,
                                ),
                              ),
                              NyanListRow(
                                leadingIcon: NyanIcons.sun,
                                title: loc.keepScreenOn,
                                subtitle: loc.keepScreenOnSubtitle,
                                trailing: NyanSwitch(
                                  value: readerPrefs.keepScreenOn,
                                  onChanged: readerPrefs.setKeepScreenOn,
                                ),
                              ),
                              NyanListRow(
                                leadingIcon: NyanIcons.phone,
                                title: loc.immersiveReading,
                                subtitle: loc.immersiveReadingSubtitle,
                                trailing: NyanSwitch(
                                  value: readerPrefs.immersive,
                                  onChanged: readerPrefs.setImmersive,
                                ),
                              ),
                              // iOS and desktop keep the volume keys to
                              // themselves.
                              if (defaultTargetPlatform == TargetPlatform.android)
                                NyanListRow(
                                  leadingIcon: NyanIcons.pageTurnVertical,
                                  title: loc.volumeKeyPageTurn,
                                  subtitle: loc.volumeKeyPageTurnSubtitle,
                                  trailing: NyanSwitch(
                                    value: readerPrefs.volumeKeysTurnPages,
                                    onChanged: readerPrefs.setVolumeKeysTurnPages,
                                  ),
                                ),
                              NyanListRow(
                                leadingIcon: NyanIcons.bell,
                                title: loc.readingReminder,
                                subtitle: loc.readingReminderSubtitle,
                                trailing: NyanSwitch(
                                  value: reminderService.isEnabled,
                                  onChanged: reminderService.setEnabled,
                                ),
                              ),
                              if (reminderService.isEnabled)
                                NyanListRow(
                                  title: loc.reminderInterval,
                                  subtitle: _reminderIntervalLabel(
                                    reminderService.intervalMinutes,
                                    loc,
                                  ),
                                  // Spec: `padding: "12px 16px 12px 52px"` —
                                  // 52pt left aligns the text after the icon-chip
                                  // area (36pt chip + 12pt gap + 4pt nudge = 52).
                                  contentPadding: const EdgeInsets.fromLTRB(
                                    52,
                                    NyanSpacing.space12,
                                    NyanSpacing.space16,
                                    NyanSpacing.space12,
                                  ),
                                  showChevron: true,
                                  onTap: () => _pickReminderInterval(
                                    context,
                                    reminderService,
                                    loc,
                                  ),
                                ),
                              StatefulBuilder(
                                builder: (context, setLocalState) {
                                  final bookshelfPrefs =
                                      ref.read(bookshelfPreferencesRpProvider);
                                  return NyanListRow(
                                    leadingIcon: NyanIcons.delete,
                                    title: loc.deleteFilesOnRemove,
                                    subtitle: loc.deleteFilesOnRemoveSubtitle,
                                    trailing: NyanSwitch(
                                      value: bookshelfPrefs.deleteFilesOnRemove,
                                      onChanged: (value) async {
                                        await bookshelfPrefs
                                            .setDeleteFilesOnRemove(value);
                                        setLocalState(() {});
                                      },
                                    ),
                                  );
                                },
                              ),
                            ],
                          );
                        },
                      ),
                      // ── Data Management ───────────────────────────────────
                      NyanSectionHeader(
                        title: loc.dataManagement,
                        withLeadingDot: true,
                      ),
                      NyanRowGroup(
                        children: [
                          NyanListRow(
                            leadingIcon: NyanIcons.exportData,
                            title: loc.exportData,
                            subtitle: loc.exportDataSubtitle,
                            showChevron: true,
                            onTap: () => _handleExportData(context, ref),
                          ),
                          NyanListRow(
                            leadingIcon: NyanIcons.cloudDownload,
                            title: loc.importData,
                            subtitle: loc.importDataSubtitle,
                            showChevron: true,
                            onTap: () => _handleImportData(context, ref),
                          ),
                        ],
                      ),

                      // ── Admin — debug builds only, when the user is Pro ───
                      // Spec (bundle4.jsx): Admin section with subtitle only when isPro=true.
                      if (kDebugMode && featureManager.isPro) ...[
                        NyanSectionHeader(
                          title: loc.admin,
                          withLeadingDot: true,
                        ),
                        NyanRowGroup(
                          children: [
                            NyanListRow(
                              leadingIcon: NyanIcons.adminPanel,
                              title: loc.adminPanel,
                              subtitle: loc.adminPanelSubtitle,
                              showChevron: true,
                              onTap: () => context.push('/admin'),
                            ),
                          ],
                        ),
                      ],

                      // ── About ─────────────────────────────────────────────
                      NyanSectionHeader(
                        title: loc.about,
                        withLeadingDot: true,
                      ),
                      _AboutCard(),
                      const SizedBox(height: NyanSpacing.space12),
                      NyanRowGroup(
                        children: [
                          NyanListRow(
                            leadingIcon: NyanIcons.info,
                            title: loc.license,
                            subtitle: loc.licenseSubtitle,
                            showChevron: true,
                            onTap: () => unawaited(_showLicenses(context, loc)),
                          ),
                          NyanListRow(
                            leadingIcon: NyanIcons.shield,
                            title: loc.privacyPolicy,
                            subtitle: loc.privacyPolicySubtitle,
                            showChevron: true,
                            onTap: () => Navigator.of(context).push(
                              nyanPageRoute<void>(
                                context,
                                (_) => const PrivacyPolicyPage(),
                              ),
                            ),
                          ),
                          NyanListRow(
                            leadingIcon: NyanIcons.bug,
                            title: loc.diagnosticLog,
                            subtitle: loc.diagnosticLogSubtitle,
                            showChevron: true,
                            onTap: () => _handleExportLog(context, ref),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showLicenses(BuildContext context, AppLocalizations loc) async {
    final version = await appVersion();
    if (!context.mounted) return;
    showLicensePage(
      context: context,
      applicationName: 'Nyan Read',
      applicationVersion: version,
      applicationLegalese: loc.licenseLegalese,
    );
  }

  // ── Picker launchers ────────────────────────────────────────────────────────

  Future<void> _pickTheme(
    BuildContext context,
    dynamic themeManager,
    AppLocalizations loc,
  ) async {
    final preset = await showNyanOptionSheet<ThemePreset>(
      context: context,
      title: loc.themePreset,
      subtitle: loc.themePresetSubtitle,
      options: [
        NyanOptionItem(
          value: ThemePreset.creamLight,
          label: loc.themeCreamLight,
          hint: loc.themeCreamLightHint,
          swatch: NyanColors.creamBackground,
        ),
        NyanOptionItem(
          value: ThemePreset.sumiDark,
          label: loc.themeSumiDark,
          hint: loc.themeSumiDarkHint,
          swatch: NyanColors.inkNightBackground,
        ),
        NyanOptionItem(
          value: ThemePreset.matchSystem,
          label: loc.themeMatchSystem,
          hint: loc.themeMatchSystemHint,
          // Half-cream/half-dark diagonal gradient swatch.
          swatchGradient: matchSystemSwatchGradient,
        ),
      ],
      currentValue: themeManager.currentPreset,
    );
    if (preset != null) await themeManager.setPreset(preset);
  }

  /// Each language in its own script. Spec: English first, then 中文.
  static final _languageNames = {
    const Locale('en'): 'English',
    const Locale('zh'): '简体中文',
    LanguageManager.traditionalChinese: '繁體中文',
  };

  Future<void> _pickLanguage(
    BuildContext context,
    dynamic languageManager,
    AppLocalizations loc,
  ) async {
    final locale = await showNyanOptionSheet<Locale>(
      context: context,
      title: loc.language,
      subtitle: loc.languageSubtitle,
      options: [
        for (final (locale, hint) in [
          (const Locale('en'), loc.languageEnglishHint),
          (const Locale('zh'), loc.languageChineseHint),
          (LanguageManager.traditionalChinese, loc.languageTraditionalHint),
        ])
          NyanOptionItem(
            value: locale,
            label: _languageNames[locale]!,
            hint: hint,
          ),
      ],
      currentValue: languageManager.locale,
    );
    if (locale != null) await languageManager.setLocale(locale);
  }

  Future<void> _pickPageTurnMode(
    BuildContext context,
    ReaderPreferencesService readerPrefs,
    AppLocalizations loc,
  ) async {
    final mode = await showNyanOptionSheet<PageTurnMode>(
      context: context,
      title: loc.pageTurnMode,
      subtitle: loc.pageTurnModeSubtitle,
      options: [
        NyanOptionItem(
          value: PageTurnMode.tap,
          label: loc.pageTurnLeftRight,
          hint: loc.pageTurnLeftRightHint,
          icon: NyanIcons.pageTurnHorizontal,
        ),
        NyanOptionItem(
          value: PageTurnMode.swipe,
          label: loc.pageTurnUpDown,
          hint: loc.pageTurnUpDownHint,
          icon: NyanIcons.pageTurnVertical,
        ),
      ],
      currentValue: readerPrefs.pageTurnMode,
    );
    if (mode != null) await readerPrefs.setPageTurnMode(mode);
  }

  Future<void> _pickReminderInterval(
    BuildContext context,
    dynamic reminderService,
    AppLocalizations loc,
  ) async {
    final interval = await showNyanOptionSheet<int>(
      context: context,
      title: loc.reminderInterval,
      subtitle: loc.reminderIntervalSubtitle,
      options: _kReminderIntervals
          .map(
            (m) => NyanOptionItem(
              value: m,
              label: _reminderIntervalLabel(m, loc),
            ),
          )
          .toList(),
      currentValue: reminderService.intervalMinutes,
    );
    if (interval != null) reminderService.setIntervalMinutes(interval);
  }

  // ── Label helpers ───────────────────────────────────────────────────────────

  String _themeName(ThemePreset preset, AppLocalizations loc) {
    switch (preset) {
      case ThemePreset.creamLight:
        return loc.themeCreamLight;
      case ThemePreset.sumiDark:
        return loc.themeSumiDark;
      case ThemePreset.matchSystem:
        return loc.themeMatchSystem;
    }
  }

  String _pageTurnSubtitle(PageTurnMode mode, AppLocalizations loc) {
    switch (mode) {
      case PageTurnMode.tap:
        return loc.pageTurnLeftRight;
      case PageTurnMode.swipe:
        return loc.pageTurnUpDown;
      case PageTurnMode.disabled:
        return loc.pageTurnDisabled;
    }
  }

  String _reminderIntervalLabel(int minutes, AppLocalizations loc) {
    switch (minutes) {
      case 15:
        return loc.reminderEvery15min;
      case 30:
        return loc.reminderEvery30min;
      case 45:
        return loc.reminderEvery45min;
      case 60:
        return loc.reminderEveryHour;
      case 90:
        return loc.reminderEvery90min;
      default:
        return loc.reminderMinutes(minutes);
    }
  }
}

// ── About card ────────────────────────────────────────────────────────────────

class _AboutCard extends StatelessWidget {
  static final Future<String> _version = appVersion();

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;

    // Spec (bundle4.jsx): surface bg, r-card-nested (16pt), divider@36% border,
    // 16pt padding, gap-14 row: 56×56 icon container + text column.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: nyan.surface,
        borderRadius: BorderRadius.circular(NyanRadius.cardNested),
        border: Border.all(
          color: nyan.divider.withValues(alpha: 0.36),
          width: 0.72,
        ),
        boxShadow: NyanShadows.settingsGrouped(nyan),
      ),
      child: Padding(
        padding: const EdgeInsets.all(NyanSpacing.space16),
        child: Row(
          children: [
            // Spec: 56×56, r-card-nested bg, ph-book-open 26pt in primary.
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Color.alphaBlend(
                  nyan.primary.withValues(alpha: 0.12),
                  nyan.surfaceMuted,
                ),
                borderRadius: BorderRadius.circular(NyanRadius.cardNested),
              ),
              child: Icon(NyanIcons.book, size: 26, color: nyan.primary),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nyan Read',
                  style: TextStyle(
                    fontFamily: NyanTypography.uiFontFamily,
                    // Spec: `font: "600 18px/1.2"` (bundle4.jsx About).
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    color: nyan.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                FutureBuilder<String>(
                  future: _version,
                  builder: (context, version) => Text(
                    'v${version.data ?? ''} · ฅ^•ﻌ•^ฅ',
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      // Spec: `font: "400 13px/1.3"`.
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      height: 1.3,
                      color: nyan.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
