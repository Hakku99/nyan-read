import 'package:flutter/painting.dart';

/// Where a link in the book text leads.
class ReaderLink {
  const ReaderLink({this.url, this.paragraphIndex, this.noteEnd});

  /// External address; null for links inside the book.
  final String? url;

  /// Target paragraph for links inside the book.
  final int? paragraphIndex;

  /// For footnotes: the note is the paragraphs from [paragraphIndex] up to
  /// (not including) this one.
  final int? noteEnd;

  bool get isNote => noteEnd != null;

  @override
  bool operator ==(Object other) =>
      other is ReaderLink &&
      other.url == url &&
      other.paragraphIndex == paragraphIndex &&
      other.noteEnd == noteEnd;

  @override
  int get hashCode => Object.hash(url, paragraphIndex, noteEnd);
}

/// Publisher formatting over `[start, end)` of a paragraph's text.
class InlineRun {
  const InlineRun(this.start, this.end,
      {this.flags = 0, this.link, this.ruby});

  static const int bold = 1;
  static const int italic = 2;
  static const int underline = 4;
  static const int strike = 8;

  /// Superscript or subscript.
  static const int small = 16;

  final int start;
  final int end;
  final int flags;
  final ReaderLink? link;

  /// Reading aid drawn above the range.
  final String? ruby;

  TextStyle apply(TextStyle base) {
    final decorations = [
      if (base.decoration != null && base.decoration != TextDecoration.none)
        base.decoration!,
      if (flags & underline != 0 || link != null) TextDecoration.underline,
      if (flags & strike != 0) TextDecoration.lineThrough,
    ];
    return base.copyWith(
      fontWeight: flags & bold != 0 ? FontWeight.w600 : null,
      fontStyle: flags & italic != 0 ? FontStyle.italic : null,
      // ponytail: smaller but on the baseline; TextStyle cannot raise text
      // and a WidgetSpan would break selection offsets.
      fontSize: flags & small != 0 ? base.fontSize! * 0.72 : null,
      decoration:
          decorations.isEmpty ? null : TextDecoration.combine(decorations),
      // A quiet line: links must not shout on the page.
      decorationColor:
          link != null ? base.color?.withValues(alpha: 0.45) : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is InlineRun &&
      other.start == start &&
      other.end == end &&
      other.flags == flags &&
      other.link == link &&
      other.ruby == ruby;

  @override
  int get hashCode => Object.hash(start, end, flags, link, ruby);
}
