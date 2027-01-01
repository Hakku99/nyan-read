import 'package:flutter/material.dart';

import '../../../core/models/book.dart';
import '../../../core/theme/nyan_radius.dart';
import '../../../core/theme/nyan_spacing.dart';
import '../../../core/theme/nyan_typography.dart';
import '../../../core/ui/components/nyan_book_cover.dart';
import '../../../core/ui/components/nyan_one_paper_sheet.dart';
import '../../../core/ui/components/nyan_primary_button.dart';
import '../../../core/ui/nyan_icons.dart';
import '../../../core/ui/nyan_theme_context.dart';
import '../../../l10n/app_localizations.dart';

/// Asks before books are deleted: which ones, and whether their files go too.
class DeleteBooksSheetContent extends StatefulWidget {
  const DeleteBooksSheetContent({
    super.key,
    required this.books,
    this.initialAlsoDeleteFiles = false,
    required this.onDelete,
    required this.onCancel,
  });

  final List<Book> books;
  final bool initialAlsoDeleteFiles;
  final ValueChanged<bool> onDelete;
  final VoidCallback onCancel;

  @override
  State<DeleteBooksSheetContent> createState() =>
      _DeleteBooksSheetContentState();
}

class _DeleteBooksSheetContentState extends State<DeleteBooksSheetContent> {
  // Leaves a gap below the status bar; the list is a peek of a few rows.
  static const double _maxHeight = 0.86;
  static const double _maxListHeight = 0.3;
  static const double _rowHeight = 64;

  late bool _alsoDeleteFiles = widget.initialAlsoDeleteFiles;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final loc = AppLocalizations.of(context)!;
    final height = MediaQuery.sizeOf(context).height;
    final rowHeight =
        MediaQuery.textScalerOf(context).scale(_rowHeight).clamp(_rowHeight, 110.0);

    TextStyle style(double size, {FontWeight? weight, bool quiet = false}) =>
        TextStyle(
          fontFamily: NyanTypography.uiFontFamily,
          fontSize: size,
          fontWeight: weight ?? FontWeight.w400,
          height: 1.4,
          color: quiet ? nyan.textSecondary : nyan.textPrimary,
        );

    Widget inset(Widget child) => Material(
          color: nyan.surfaceMuted,
          borderRadius: BorderRadius.circular(NyanRadius.paperControl),
          clipBehavior: Clip.antiAlias,
          child: child,
        );

    final bookList = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height * _maxListHeight),
      child: ListView.builder(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemExtent: rowHeight,
        itemCount: widget.books.length,
        itemBuilder: (context, index) {
          final book = widget.books[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: NyanSpacing.space12),
            child: Row(
              spacing: NyanSpacing.space12,
              children: [
                SizedBox(width: 32, child: NyanBookCover(book: book)),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            style(NyanTypography.label, weight: FontWeight.w500),
                      ),
                      Text(
                        '${book.knownAuthor ?? loc.unknownAuthor} · '
                        '${book.format.toUpperCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style(NyanTypography.small, quiet: true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    final filesOption = MergeSemantics(
      child: Semantics(
        checked: _alsoDeleteFiles,
        child: InkWell(
          onTap: () => setState(() => _alsoDeleteFiles = !_alsoDeleteFiles),
          child: Padding(
            padding: const EdgeInsets.all(NyanSpacing.space12),
            child: Row(
              spacing: NyanSpacing.space12,
              children: [
                _Tick(isOn: _alsoDeleteFiles),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(loc.alsoDeleteFilesFromDevice,
                          style: style(NyanTypography.label,
                              weight: FontWeight.w500)),
                      Text(loc.alsoDeleteFilesFromDeviceDesc,
                          style: style(NyanTypography.small, quiet: true)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return NyanOnePaperSheet(
      // Short screens scroll the middle; the buttons always stay in reach.
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: height * _maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(NyanSpacing.space20,
              NyanSpacing.space12, NyanSpacing.space20, NyanSpacing.space20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        loc.deleteBooksTitle(widget.books.length),
                        style: style(NyanTypography.section,
                            weight: FontWeight.w600),
                      ),
                      const SizedBox(height: NyanSpacing.space4),
                      Text(
                        _alsoDeleteFiles
                            ? loc.deleteBooksWithFilesBody
                            : loc.actionCannotBeUndone,
                        style: style(NyanTypography.label, quiet: true),
                      ),
                      const SizedBox(height: NyanSpacing.space12),
                      inset(bookList),
                      const SizedBox(height: NyanSpacing.space12),
                      inset(filesOption),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: NyanSpacing.space16),
              Row(
                spacing: NyanSpacing.space12,
                children: [
                  Expanded(
                    child: NyanPrimaryButton(
                      label: loc.deleteButton,
                      variant: NyanPrimaryButtonVariant.ghost,
                      labelColor: nyan.errorPrimaryTextColor,
                      expanded: true,
                      onPressed: () => widget.onDelete(_alsoDeleteFiles),
                    ),
                  ),
                  // What loses nothing is the button that stands out.
                  Expanded(
                    child: NyanPrimaryButton(
                      label: loc.cancel,
                      expanded: true,
                      onPressed: widget.onCancel,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.isOn});

  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final danger = nyan.errorPrimaryTextColor;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: isOn ? danger : nyan.surface,
        borderRadius: BorderRadius.circular(NyanRadius.paperCover),
        border: Border.all(color: isOn ? danger : nyan.borderColor, width: 1.5),
      ),
      child:
          isOn ? Icon(NyanIcons.check, size: 14, color: nyan.surface) : null,
    );
  }
}
