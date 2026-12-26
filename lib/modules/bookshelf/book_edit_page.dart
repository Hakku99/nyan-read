import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/book.dart';
import '../../core/theme/nyan_radius.dart';
import '../../core/theme/nyan_spacing.dart';
import '../../core/theme/nyan_typography.dart';
import '../../core/ui/components/nyan_book_cover_art.dart';
import '../../core/ui/components/nyan_page_header.dart';
import '../../core/ui/components/nyan_primary_button.dart';
import '../../core/ui/nyan_icons.dart';
import '../../core/ui/nyan_theme_context.dart';
import '../../core/utils/book_cover_store.dart';
import '../../core/utils/snackbar_utils.dart';
import '../../l10n/app_localizations.dart';
import '../privacy/private_content_scope.dart';
import 'bookshelf_view_model_provider.dart';

/// Edits a book's title, author and cover. Pops with the saved [Book].
class BookEditPage extends ConsumerStatefulWidget {
  const BookEditPage({super.key, required this.book});

  final Book book;

  @override
  ConsumerState<BookEditPage> createState() => _BookEditPageState();
}

class _BookEditPageState extends ConsumerState<BookEditPage> {
  late final _title = TextEditingController(text: widget.book.title);
  late final _author = TextEditingController(
      text: widget.book.author.toLowerCase() == 'unknown'
          ? ''
          : widget.book.author);
  late String? _cover = widget.book.coverPath;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    super.dispose();
  }

  void _showError(String message) =>
      SnackBarUtils.show(context, message, tone: NyanSnackTone.error);

  Future<void> _pickCover() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked =
          await FilePicker.platform.pickFiles(type: FileType.image);
      final path = picked?.files.singleOrNull?.path;
      if (path == null) return;
      // Stored right away; if the page is left without saving, the next
      // launch sweeps the unused file.
      final name = await BookCoverStore.save(widget.book.id, path);
      if (mounted) setState(() => _cover = name);
    } catch (e) {
      debugPrint('Cover import failed (${e.runtimeType})');
      if (mounted) _showError(AppLocalizations.of(context)!.bookCoverFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final loc = AppLocalizations.of(context)!;
    final title = _title.text.trim();
    if (title.isEmpty) {
      _showError(loc.bookTitleRequired);
      return;
    }
    setState(() => _busy = true);
    final edited = widget.book.copyWith(
      title: title,
      author: _author.text.trim(),
      coverPath: () => _cover,
    );
    try {
      await ref.read(bookshelfViewModelRpProvider).updateBookDetails(edited);
      if (mounted) Navigator.of(context).pop(edited);
    } catch (e) {
      debugPrint('Saving book details failed (${e.runtimeType})');
      if (!mounted) return;
      setState(() => _busy = false);
      _showError(loc.bookSaveFailed);
    }
  }

  Widget _field(String label, TextEditingController controller,
      {TextInputAction action = TextInputAction.next}) {
    final nyan = context.nyanTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: NyanTypography.uiFontFamily,
            fontSize: NyanTypography.meta,
            fontWeight: FontWeight.w500,
            color: nyan.textSecondary,
          ),
        ),
        const SizedBox(height: NyanSpacing.space8),
        TextField(
          controller: controller,
          textInputAction: action,
          maxLength: 200,
          style: TextStyle(
            fontFamily: NyanTypography.uiFontFamily,
            fontSize: NyanTypography.body,
            color: nyan.textPrimary,
          ),
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: nyan.surfaceMuted,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(NyanRadius.cardNested),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PrivateContentScope(
        isPrivate: widget.book.isPrivate,
        child: Builder(builder: _buildPage),
      );

  Widget _buildPage(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NyanPageHeader(
              title: loc.editBook,
              leading: IconButton(
                icon: const Icon(NyanIcons.back, size: 21),
                color: nyan.textPrimary,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  NyanSpacing.space16,
                  0,
                  NyanSpacing.space16,
                  NyanSpacing.space24,
                ),
                children: [
                  Center(
                    child: Container(
                      width: 120,
                      height: 156,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: nyan.surfaceMuted,
                        borderRadius:
                            BorderRadius.circular(NyanRadius.cardNested),
                      ),
                      child: NyanBookCoverArt(
                        book: widget.book.copyWith(coverPath: () => _cover),
                        iconSize: 44,
                      ),
                    ),
                  ),
                  const SizedBox(height: NyanSpacing.space12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      NyanPrimaryButton(
                        label: loc.bookCoverChange,
                        size: NyanPrimaryButtonSize.compact,
                        variant: NyanPrimaryButtonVariant.ghost,
                        onPressed: _busy ? null : _pickCover,
                      ),
                      if (_cover != null) ...[
                        const SizedBox(width: NyanSpacing.space8),
                        NyanPrimaryButton(
                          label: loc.bookCoverReset,
                          size: NyanPrimaryButtonSize.compact,
                          variant: NyanPrimaryButtonVariant.ghost,
                          onPressed: _busy
                              ? null
                              : () => setState(() => _cover = null),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: NyanSpacing.space16),
                  _field(loc.title, _title),
                  const SizedBox(height: NyanSpacing.space16),
                  _field(loc.author, _author, action: TextInputAction.done),
                  const SizedBox(height: NyanSpacing.space24),
                  NyanPrimaryButton(
                    label: loc.save,
                    expanded: true,
                    size: NyanPrimaryButtonSize.comfortable,
                    onPressed: _busy ? null : () => unawaited(_save()),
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
