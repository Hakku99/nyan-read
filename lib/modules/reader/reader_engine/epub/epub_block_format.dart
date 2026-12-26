import 'package:flutter/painting.dart';

import '../inline_run.dart';

/// One cell of a table row: `[start, end)` of the row's paragraph text.
typedef EpubTableCell = ({int start, int end, int span});

/// Publisher formatting of one paragraph. It sits beside the paragraph text
/// and never changes it, so stored positions and highlights stay valid.
class EpubBlockFormat {
  const EpubBlockFormat({
    this.runs = const [],
    this.align,
    this.indent = 0,
    this.marker = '',
    this.cells = const [],
    this.link,
  });

  final List<InlineRun> runs;
  final TextAlign? align;

  /// Nesting depth of quotes and lists.
  final int indent;

  /// List bullet or number, drawn before the text.
  final String marker;

  /// Set when the paragraph is a whole table row.
  final List<EpubTableCell> cells;

  /// Link around an image paragraph.
  final ReaderLink? link;
}

/// What a CSS rule (or an HTML tag) says about text. Null = says nothing.
class EpubTextStyle {
  const EpubTextStyle({
    this.bold,
    this.italic,
    this.underline,
    this.strike,
    this.small,
    this.align,
    this.plainList,
  });

  final bool? bold;
  final bool? italic;
  final bool? underline;
  final bool? strike;
  final bool? small;
  final TextAlign? align;

  /// `list-style: none`.
  final bool? plainList;

  EpubTextStyle merge(EpubTextStyle? over) => over == null
      ? this
      : EpubTextStyle(
          bold: over.bold ?? bold,
          italic: over.italic ?? italic,
          underline: over.underline ?? underline,
          strike: over.strike ?? strike,
          small: over.small ?? small,
          align: over.align ?? align,
          plainList: over.plainList ?? plainList,
        );

  static final _declaration = RegExp(r'([a-z-]+)\s*:\s*([^;]+)');

  /// Reads the properties the renderer honours; everything else (fonts,
  /// sizes, colours, margins) is dropped so the reader's own settings win.
  static EpubTextStyle parse(String declarations) {
    bool? bold, italic, underline, strike, small, plainList;
    TextAlign? align;
    for (final match in _declaration.allMatches(declarations.toLowerCase())) {
      final value = match.group(2)!.replaceAll('!important', '').trim();
      switch (match.group(1)) {
        case 'font-weight':
          bold = value.startsWith('bold') || (int.tryParse(value) ?? 0) >= 600;
        case 'font-style':
          italic = value.startsWith('italic') || value.startsWith('oblique');
        case 'text-decoration' || 'text-decoration-line':
          underline = value.contains('underline');
          strike = value.contains('line-through');
        case 'vertical-align':
          small = value == 'super' || value == 'sub';
        case 'text-align':
          align = switch (value) {
            'center' => TextAlign.center,
            'right' || 'end' => TextAlign.right,
            _ => TextAlign.start,
          };
        case 'list-style' || 'list-style-type':
          plainList = value.split(' ').contains('none');
      }
    }
    return EpubTextStyle(
      bold: bold,
      italic: italic,
      underline: underline,
      strike: strike,
      small: small,
      align: align,
      plainList: plainList,
    );
  }
}

/// The CSS an EPUB chapter uses, reduced to `tag`, `.class` and `tag.class`
/// rules.
///
/// ponytail: selectors with combinators, ids or pseudo-classes are skipped;
/// real books style prose with classes. Add matching if one needs it.
class EpubStylesheet {
  final _rules = <String, EpubTextStyle>{};

  static final _comment = RegExp(r'/\*.*?\*/', dotAll: true);
  static final _rule = RegExp(r'([^{}]+)\{([^{}]*)\}');
  static final _selector = RegExp(r'^[a-z0-9*]*(\.[\w\u0080-\uffff-]+)?$');

  bool get isEmpty => _rules.isEmpty;

  void addCss(String css) {
    for (final match in _rule.allMatches(css.replaceAll(_comment, ''))) {
      final style = EpubTextStyle.parse(match.group(2)!);
      for (final raw in match.group(1)!.split(',')) {
        final trimmed = raw.trim();
        final dot = trimmed.indexOf('.');
        // Tags are case-insensitive, classes are not.
        final selector = dot < 0
            ? trimmed.toLowerCase()
            : trimmed.substring(0, dot).toLowerCase() + trimmed.substring(dot);
        if (selector.isEmpty || !_selector.hasMatch(selector)) continue;
        _rules[selector] =
            (_rules[selector] ?? const EpubTextStyle()).merge(style);
      }
    }
  }

  EpubTextStyle resolve(String tag, Iterable<String> classes) {
    var style = const EpubTextStyle().merge(_rules[tag]);
    if (classes.isEmpty) return style;
    for (final name in classes) {
      style = style.merge(_rules['.$name']);
    }
    for (final name in classes) {
      style = style.merge(_rules['$tag.$name']);
    }
    return style;
  }
}
