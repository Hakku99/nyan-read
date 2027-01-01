import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../theme/nyan_colors.dart';
import '../../theme/nyan_radius.dart';
import '../../theme/nyan_typography.dart';
import '../../utils/book_cover_store.dart';
import '../../utils/own_book_covers.dart';
import '../nyan_theme_context.dart';
import 'nyan_cover_label.dart';

/// A book's cover (AGENTS.md §4.3): the picture the user chose, else the one
/// inside the book, else a paper cover with the title on it.
///
/// Fills the width it is given. Not read out: the title stands next to it.
class NyanBookCover extends StatefulWidget {
  const NyanBookCover({super.key, required this.book});

  final Book book;

  static const double aspectRatio = 120 / 156;

  @override
  State<NyanBookCover> createState() => _NyanBookCoverState();
}

class _NyanBookCoverState extends State<NyanBookCover> {
  File? _own;

  @override
  void initState() {
    super.initState();
    _loadOwn();
  }

  @override
  void didUpdateWidget(NyanBookCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.book.id != widget.book.id ||
        oldWidget.book.coverPath != widget.book.coverPath) {
      _own = null;
      _loadOwn();
    }
  }

  void _loadOwn() {
    final book = widget.book;
    if (book.coverPath != null || !OwnBookCovers.mayHaveOne(book)) return;
    if (OwnBookCovers.isKnown(book.id)) {
      _own = OwnBookCovers.known(book.id);
      return;
    }
    // Reports nothing: a book without a readable cover keeps the paper one.
    OwnBookCovers.load(book, isWanted: () => mounted && widget.book.id == book.id)
        .then((file) {
      if (file != null && mounted && widget.book.id == book.id) {
        setState(() => _own = file);
      }
    }).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final nyan = context.nyanTheme;
    final file = BookCoverStore.fileFor(widget.book) ?? _own;
    final plain = NyanPaperCover(
      title: widget.book.title,
      seed: widget.book.contentSignature ?? widget.book.id,
    );
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: NyanBookCover.aspectRatio,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(NyanRadius.paperCover),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(NyanRadius.paperCover),
              // Paper on paper, and dark pictures on a dark page, need an edge.
              border:
                  Border.all(color: nyan.textPrimary.withValues(alpha: 0.16)),
            ),
            child: file == null
                ? plain
                : Image.file(
                    file,
                    fit: BoxFit.cover,
                    cacheWidth: 360,
                    errorBuilder: (_, __, ___) => plain,
                  ),
          ),
        ),
      ),
    );
  }
}

/// The cover of a book that brings none: plain paper with the title printed on
/// it, and a narrow spine in a quiet colour of its own.
class NyanPaperCover extends StatelessWidget {
  const NyanPaperCover({super.key, required this.title, required this.seed});

  final String title;

  /// The same seed always gives the same spine.
  final String seed;

  /// Below this width the title would be a smudge; it stands next to the cover.
  static const double _minTitledWidth = 56;

  static Color spineFor(String seed) {
    // Not String.hashCode: that may differ between runs and platforms.
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x3FFFFFFF;
    }
    return NyanColors.spines[hash % NyanColors.spines.length];
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.nyanTheme.brightness == Brightness.dark;
    final ink = dark ? NyanColors.paperDarkText : NyanColors.paperLightText;
    return LayoutBuilder(builder: (context, box) {
      final unit = box.maxWidth / 100;
      return ColoredBox(
        color: dark ? NyanColors.paperDarkMuted : NyanColors.coverPaper,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: unit * 9, child: ColoredBox(color: spineFor(seed))),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: unit * 14),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: box.maxWidth < _minTitledWidth
                      // Where the title would be.
                      ? SizedBox(
                          width: unit * 4,
                          height: unit * 42,
                          child: ColoredBox(color: ink.withValues(alpha: 0.35)),
                        )
                      : _title(unit, ink),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _title(double unit, Color ink) {
    final label = NyanCoverLabel.of(title);
    // Part of the picture: grows with the cover, not with the system font.
    TextStyle style(double size, double height) => TextStyle(
          fontFamily: NyanTypography.readingSerifFontFamily,
          fontSize: unit * size,
          height: height,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          color: ink,
        );
    if (label.isVertical) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        textDirection: TextDirection.rtl,
        spacing: unit * 3,
        children: [
          for (final column in label.columns)
            Text(
              column.runes.map(String.fromCharCode).join('\n'),
              textScaler: TextScaler.noScaling,
              style: style(12.5, 1.15),
            ),
        ],
      );
    }
    final volume = label.volume;
    const size = 10.5;
    const inner = 74.0;
    // Chinese breaks anywhere and would leave one character on the last line:
    // share the characters out over the lines instead.
    final count = label.body.runes.length;
    final perLine = (inner / size).floor();
    final lines = (count / perLine).ceil();
    final bodyWidth = label.body.contains(' ') || count == 0
        ? inner
        : ((count / lines).ceil() * size + 1).clamp(0.0, inner);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: unit * bodyWidth,
          child: Text(
            label.body,
            maxLines: volume == null ? 4 : 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            textScaler: TextScaler.noScaling,
            style: style(size, 1.35),
          ),
        ),
        if (volume != null)
          SizedBox(
            width: unit * inner,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                volume,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: style(size, 1.35),
              ),
            ),
          ),
      ],
    );
  }
}
