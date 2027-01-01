import 'dart:io';
import 'dart:ui' as ui;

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
/// inside the book, else a cloth cover with the title on a label.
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
    // Reports nothing: a book without a readable cover keeps the cloth one.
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
    final dark = nyan.brightness == Brightness.dark;
    final cloth = NyanClothCover(
      title: widget.book.title,
      seed: widget.book.contentSignature ?? widget.book.id,
    );
    final file = BookCoverStore.fileFor(widget.book) ?? _own;
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: NyanBookCover.aspectRatio,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(NyanRadius.paperCover),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(NyanRadius.paperCover),
              // The darker cloths would melt into a dark page.
              border: dark
                  ? Border.all(color: nyan.textPrimary.withValues(alpha: 0.22))
                  : null,
            ),
            child: file == null
                ? cloth
                : Image.file(
                    file,
                    fit: BoxFit.cover,
                    cacheWidth: 360,
                    errorBuilder: (_, __, ___) => cloth,
                  ),
          ),
        ),
      ),
    );
  }
}

/// The cover of a book that brings none: plain cloth and a paper label.
class NyanClothCover extends StatelessWidget {
  const NyanClothCover({super.key, required this.title, required this.seed});

  final String title;

  /// The same seed always gives the same colour.
  final String seed;

  /// Below this width the title would be a smudge; it stands next to the cover.
  static const double _minLabelledWidth = 56;

  static Color colorFor(String seed) {
    // Not String.hashCode: that may differ between runs and platforms.
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x3FFFFFFF;
    }
    return NyanColors.cloth[hash % NyanColors.cloth.length];
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.nyanTheme.brightness == Brightness.dark;
    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth;
      return CustomPaint(
        painter: _ClothPainter(colorFor(seed)),
        child: Align(
          alignment: const Alignment(0.06, -1),
          child: Padding(
            padding: EdgeInsets.only(top: width * 0.1),
            child: _label(width, dark),
          ),
        ),
      );
    });
  }

  Widget _label(double width, bool dark) {
    final paper = dark ? NyanColors.paperDarkText : NyanColors.paperLight;
    final blank = width < _minLabelledWidth;
    final unit = width / 100;
    return Container(
      width: blank ? unit * 24 : null,
      height: blank ? unit * 46 : null,
      padding: EdgeInsets.all(unit * 0.9),
      color: paper,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(
            color: NyanColors.paperLightText.withValues(alpha: 0.4),
            width: unit * 0.7,
          ),
        ),
        child: blank ? null : _text(unit),
      ),
    );
  }

  Widget _text(double unit) {
    final label = NyanCoverLabel.of(title);
    // Part of the picture: grows with the cover, not with the system font.
    TextStyle style(double size, double height) => TextStyle(
          fontFamily: NyanTypography.readingSerifFontFamily,
          fontSize: unit * size,
          height: height,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          color: NyanColors.paperLightText,
        );
    if (label.isVertical) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: unit * 2.6, vertical: unit * 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          textDirection: TextDirection.rtl,
          spacing: unit * 2.4,
          children: [
            for (final column in label.columns)
              Text(
                column.runes.map(String.fromCharCode).join('\n'),
                textScaler: TextScaler.noScaling,
                style: style(12.5, 1.12),
              ),
          ],
        ),
      );
    }
    final volume = label.volume;
    const size = 10.5;
    const inner = 66.0;
    // Chinese breaks anywhere and would leave one character on the last line:
    // share the characters out over the lines instead.
    final count = label.body.runes.length;
    final perLine = (inner / size).floor();
    final lines = (count / perLine).ceil();
    final bodyWidth = label.body.contains(' ')
        ? inner
        : ((count / lines).ceil() * size + 1).clamp(0.0, inner);
    return SizedBox(
      width: unit * 72,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: unit * 2, vertical: unit * 4),
        child: Column(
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
                style: style(size, 1.3),
              ),
            ),
            if (volume != null)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  volume,
                  maxLines: 1,
                  textScaler: TextScaler.noScaling,
                  style: style(size, 1.3),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ClothPainter extends CustomPainter {
  const _ClothPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = color);
    // The weave: two repeating stripes, so a cover costs two rectangles while
    // the shelf scrolls, however many threads it shows.
    for (final (to, thread) in const [
      (Offset(0, 3), Color(0x12FFFFFF)),
      (Offset(3, 0), Color(0x12000000)),
    ]) {
      const clear = Color(0x00000000);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, to,
              [thread, thread, clear, clear], const [0, 0.34, 0.34, 1],
              TileMode.repeated),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.07, 0, size.width * 0.015, size.height),
      Paint()..color = const Color(0x2E000000),
    );
  }

  @override
  bool shouldRepaint(_ClothPainter oldDelegate) => oldDelegate.color != color;
}
