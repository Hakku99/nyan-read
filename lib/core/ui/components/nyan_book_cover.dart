import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../theme/nyan_radius.dart';
import '../../utils/book_cover_store.dart';
import '../../utils/own_book_covers.dart';
import '../nyan_icons.dart';
import '../nyan_theme_context.dart';

/// A book's cover (AGENTS.md §4.3): the picture the user chose, else the one
/// inside the book, else the house cover: a soft tint with an open book.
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
    // Reports nothing: a book without a readable cover keeps the house one.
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
    final house = LayoutBuilder(
      builder: (context, box) => ColoredBox(
        color: Color.alphaBlend(
            nyan.primary.withValues(alpha: 0.12), nyan.surface),
        child: Center(
          child: Icon(
            NyanIcons.book,
            size: (box.maxWidth * 0.23).clamp(20, 44),
            color: nyan.primary,
          ),
        ),
      ),
    );
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: NyanBookCover.aspectRatio,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(NyanRadius.chip),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(NyanRadius.chip),
              border: Border.all(
                  color: nyan.divider.withValues(alpha: 0.3), width: 0.5),
            ),
            child: file == null
                ? house
                : Image.file(
                    file,
                    fit: BoxFit.cover,
                    cacheWidth: 360,
                    errorBuilder: (_, __, ___) => house,
                  ),
          ),
        ),
      ),
    );
  }
}
