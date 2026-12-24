import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../utils/book_cover_store.dart';
import '../nyan_icons.dart';
import '../nyan_theme_context.dart';

/// What goes inside a shelf cover slot: the cover the user chose, or the
/// house book glyph. The slot itself (size, radius, border) stays the caller's.
class NyanBookCoverArt extends StatelessWidget {
  const NyanBookCoverArt({super.key, required this.book, this.iconSize = 26});

  final Book book;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final glyph = Center(
      child: Icon(NyanIcons.book,
          size: iconSize, color: context.nyanTheme.primary),
    );
    final file = BookCoverStore.fileFor(book);
    if (file == null) return glyph;
    return SizedBox.expand(
      child: Image.file(
        file,
        fit: BoxFit.cover,
        cacheWidth: 360,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) => glyph,
      ),
    );
  }
}
