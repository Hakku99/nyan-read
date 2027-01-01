import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

import '../../core/models/book.dart';
import '../../core/theme/nyan_radius.dart';
import '../../core/theme/nyan_spacing.dart';
import '../../core/theme/nyan_typography.dart';
import '../../core/ui/components/nyan_book_cover.dart';
import '../../core/ui/components/nyan_primary_button.dart';
import '../../core/ui/components/nyan_reading_progress.dart';
import '../../core/ui/components/nyan_square_action_button.dart';
import '../../core/ui/components/nyan_switch.dart';
import '../../core/ui/nyan_icons.dart';
import '../../core/ui/nyan_theme_context.dart';
import '../../core/utils/book_source_access.dart';
import '../../core/utils/snackbar_utils.dart';
import '../../l10n/app_localizations.dart';
import '../notes/book_annotations_provider.dart';
import '../notes/notes_list_page.dart';
import '../privacy/private_content_scope.dart';
import 'book_edit_page.dart';
import 'bookshelf_view_model_provider.dart';
import 'widgets/book_page_header.dart';
import 'widgets/book_tags_sheet.dart';

String _friendlySourceSummary(String locator, AppLocalizations loc) {
  final t = locator.trim();
  if (t.isEmpty) {
    return loc.bookDetailsSourceSummaryImported;
  }
  if (t.startsWith('content://')) {
    final lower = t.toLowerCase();
    if (lower.contains('downloads')) {
      return loc.bookDetailsSourceSummaryDownloads;
    }
    return loc.bookDetailsSourceSummaryImported;
  }
  final name = p.basename(t);
  if (name.isNotEmpty) {
    return name;
  }
  return loc.bookDetailsSourceSummaryImported;
}

class BookDetailsPage extends ConsumerStatefulWidget {
  const BookDetailsPage({super.key, required this.book});

  final Book book;

  @override
  ConsumerState<BookDetailsPage> createState() => _BookDetailsPageState();
}

class _BookDetailsPageState extends ConsumerState<BookDetailsPage> {
  // Edited here, so the page shows the change before the shelf reloads.
  late Book book = widget.book;

  /// Null until the source was looked at.
  bool? _isAvailable;
  late Future<int> _highlightCount = _countHighlights();

  @override
  void initState() {
    super.initState();
    // Reports nothing: an unreadable source comes back as false.
    unawaited(BookSourceAccess.isAvailable(book).then((available) {
      if (mounted) setState(() => _isAvailable = available);
    }));
  }

  Future<void> _edit() async {
    final edited = await Navigator.of(context).push<Book>(
      MaterialPageRoute(builder: (_) => BookEditPage(book: book)),
    );
    if (edited != null && mounted) setState(() => book = edited);
  }

  Future<void> _editTags(BuildContext context) async {
    final before = book.tags.toSet();
    final vm = ref.read(bookshelfViewModelRpProvider);
    final after = await showBookTagsSheet(
      context: context,
      known: vm.tagsFor(isPrivate: book.isPrivate),
      selected: before,
    );
    if (after == null || !context.mounted) return;
    await _apply(context, book.copyWith(tags: after.toList()),
        () => vm.updateTags([book], before, after));
  }

  Future<void> _setFinished(BuildContext context, bool finished) => _apply(
        context,
        book.copyWith(
            finishedAt: () =>
                finished ? DateTime.now().millisecondsSinceEpoch : null),
        () => ref
            .read(bookshelfViewModelRpProvider)
            .setFinished([book], finished),
      );

  Future<void> _apply(
      BuildContext context, Book edited, Future<void> Function() save) async {
    try {
      await save();
      if (mounted) setState(() => book = edited);
    } catch (e) {
      debugPrint('Saving book failed (${e.runtimeType})');
      if (!context.mounted) return;
      SnackBarUtils.show(context, AppLocalizations.of(context)!.bookSaveFailed,
          tone: NyanSnackTone.error);
    }
  }

  Future<int> _countHighlights() async {
    try {
      final highlights =
          await ref.read(bookAnnotationsRpProvider).loadHighlights(book.id);
      return highlights.length;
    } catch (e) {
      debugPrint('Counting highlights failed: ${e.runtimeType}');
      rethrow; // The row says so instead of "no highlights".
    }
  }

  /// No reader is running here, so the list has no way to jump to the text.
  Future<void> _openHighlights() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NotesListPage(
          bookId: book.id,
          bookTitle: book.title,
          isPdf: book.format == 'pdf',
        ),
      ),
    );
    if (!mounted) return;
    // Some may have been deleted there. A block body: an arrow would hand the
    // future to setState, which asserts.
    setState(() {
      _highlightCount = _countHighlights();
    });
  }

  @override
  Widget build(BuildContext context) => PrivateContentScope(
        isPrivate: book.isPrivate,
        child: Builder(builder: _buildPage),
      );

  Widget _buildPage(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final nyan = context.nyanTheme;
    final isMissing = _isAvailable == false;
    String day(int ms) => DateFormat('yyyy-MM-dd')
        .format(DateTime.fromMillisecondsSinceEpoch(ms));

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BookPageHeader(
              title: loc.bookDetails,
              action: NyanSquareActionButton(
                icon: NyanIcons.editNote,
                tooltip: loc.editBook,
                onPressed: _edit,
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(NyanSpacing.space16,
                    NyanSpacing.space8, NyanSpacing.space16, NyanSpacing.space24),
                children: [
                  Center(
                    child: SizedBox(width: 132, child: NyanBookCover(book: book)),
                  ),
                  const SizedBox(height: NyanSpacing.space16),
                  SelectableText(
                    book.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      fontSize: NyanTypography.section,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: nyan.textPrimary,
                    ),
                  ),
                  const SizedBox(height: NyanSpacing.space4),
                  Text(
                    book.knownAuthor ?? loc.unknownAuthor,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: NyanTypography.uiFontFamily,
                      fontSize: NyanTypography.label,
                      height: 1.4,
                      color: nyan.textSecondary,
                    ),
                  ),
                  const SizedBox(height: NyanSpacing.space16),
                  NyanPrimaryButton(
                    label: isMissing
                        ? loc.fileUnavailableCta
                        : book.currentProgress > 0
                            ? loc.continueReading
                            : loc.startReading,
                    expanded: true,
                    onPressed: isMissing
                        ? null
                        : () => context.pushReplacement('/reader/${book.id}'),
                  ),
                  if (isMissing) ...[
                    const SizedBox(height: NyanSpacing.space12),
                    _MissingNotice(message: loc.bookSourceUnavailableNotice),
                  ],
                  const SizedBox(height: NyanSpacing.space24),
                  _Group(children: [
                    _Row(
                      label: loc.readingProgress,
                      value: NyanReadingProgress.percent(book.currentProgress),
                    ),
                    _Row(
                      label: loc.lastOpened,
                      value: book.lastReadAt == null
                          ? loc.neverRead
                          : day(book.lastReadAt!),
                    ),
                    MergeSemantics(
                      child: _Row(
                        label: loc.shelfFilterFinished,
                        onTap: () => _setFinished(context, !book.isFinished),
                        trailing: NyanSwitch(
                          value: book.isFinished,
                          onChanged: (on) => _setFinished(context, on),
                        ),
                      ),
                    ),
                    _Row(
                      label: loc.bookTags,
                      value: book.tags.isEmpty
                          ? loc.bookTagsNone
                          : book.tags.join(' · '),
                      onTap: () => _editTags(context),
                    ),
                    FutureBuilder<int>(
                      future: _highlightCount,
                      builder: (context, snapshot) => _Row(
                        label: loc.highlightsAndNotes,
                        value: snapshot.hasError
                            ? loc.failedToLoadHighlights
                            : switch (snapshot.data) {
                                null => '',
                                0 => loc.noHighlightsYet,
                                final count => loc.highlightsCount(count),
                              },
                        onTap: _openHighlights,
                      ),
                    ),
                  ]),
                  const SizedBox(height: NyanSpacing.space16),
                  _Group(children: [
                    _Row(
                      label: loc.privacy,
                      value: book.isPrivate ? loc.privateShelf : loc.publicShelf,
                    ),
                    if (book.addedAt case final addedAt?)
                      _Row(label: loc.added, value: day(addedAt)),
                    _Row(label: loc.format, value: book.format.toUpperCase()),
                    _Row(
                      label: loc.originalPath,
                      value: isMissing
                          ? loc.fileNotFound
                          : _friendlySourceSummary(book.sourceLocator, loc),
                    ),
                    _Row(
                      label: loc.copyPath,
                      icon: NyanIcons.copy,
                      onTap: () {
                        // Not waited for: nothing depends on it.
                        unawaited(Clipboard.setData(
                            ClipboardData(text: book.sourceLocator)));
                        SnackBarUtils.show(context, loc.filePathCopied);
                      },
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rows on one sheet of paper, parted by lines.
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return Material(
      color: nyan.surface,
      borderRadius: BorderRadius.circular(NyanRadius.cardNested),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: NyanSpacing.space16,
                endIndent: NyanSpacing.space16,
                color: nyan.surfaceMuted,
              ),
            child,
          ],
        ],
      ),
    );
  }
}

/// A label and its value; with [onTap] it leads somewhere.
class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    this.value = '',
    this.trailing,
    this.icon = NyanIcons.chevronRight,
    this.onTap,
  });

  final String label;
  final String value;

  /// Takes the place of [value] and [icon].
  final Widget? trailing;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: NyanSpacing.space16),
        child: LayoutBuilder(
          builder: (context, box) => Row(
          spacing: NyanSpacing.space12,
          children: [
            ConstrainedBox(
              // Leaves the value room when the label is long.
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.45),
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.label,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                  color: nyan.textPrimary,
                ),
              ),
            ),
            Expanded(
              child: trailing != null
                  ? Align(alignment: Alignment.centerRight, child: trailing)
                  : Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: NyanSpacing.space12),
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: NyanTypography.uiFontFamily,
                          fontSize: NyanTypography.label,
                          height: 1.4,
                          color: nyan.textSecondary,
                        ),
                      ),
                    ),
            ),
            if (onTap != null && trailing == null)
              Icon(icon, size: 16, color: nyan.textSecondary),
          ],
          ),
        ),
      ),
    );
    return onTap == null
        ? MergeSemantics(child: row)
        : InkWell(onTap: onTap, child: row);
  }
}

class _MissingNotice extends StatelessWidget {
  const _MissingNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: nyan.errorBackgroundColor,
        borderRadius: BorderRadius.circular(NyanRadius.chip),
      ),
      child: Padding(
        padding: const EdgeInsets.all(NyanSpacing.space12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: NyanSpacing.space8,
          children: [
            Icon(NyanIcons.warning, size: 20, color: nyan.errorPrimaryTextColor),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: NyanTypography.uiFontFamily,
                  fontSize: NyanTypography.label,
                  height: 1.4,
                  color: nyan.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
