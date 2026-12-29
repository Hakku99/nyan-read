import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/models/highlight.dart';
import 'package:nyan_read/modules/notes/notes_export.dart';

Highlight _h(int paragraph, int start, String text, [String? note]) =>
    Highlight(
      id: '$paragraph-$start',
      bookId: 'b',
      paragraphIndex: paragraph,
      startOffset: start,
      endOffset: start + text.length,
      selectedText: text,
      colorCode: HighlightColors.yellow,
      note: note,
      createdAt: DateTime(2026, 1, 9),
    );

void main() {
  String export(NotesFormat format) => formatNotes(
        bookTitle: '书',
        highlights: [
          _h(7, 0, 'last'),
          _h(2, 30, 'second', '  mine  '),
          _h(2, 4, 'first\nline two', ' '),
        ],
        format: format,
        noteLabel: 'Note:',
        placeOf: (h) => 'P${h.paragraphIndex + 1}',
      );

  test('Markdown: book order, every quoted line marked, blank notes dropped',
      () {
    expect(export(NotesFormat.markdown), '''
# 书

> first
> line two

*P3 · 2026-01-09*

> second

**Note:** mine

*P3 · 2026-01-09*

> last

*P8 · 2026-01-09*
''');
  });

  test('plain text carries no Markdown marks', () {
    final text = export(NotesFormat.text);
    expect(text, startsWith('书\n\n----\n\nfirst\nline two\n'));
    expect(text, contains('\nNote: mine\n'));
    expect(text, isNot(contains(RegExp(r'[>*#]'))));
  });

  test('file names: no reserved characters, bounded, never empty', () {
    expect(notesFileName('a/b: "c"?', NotesFormat.markdown), 'a b c.md');
    expect(notesFileName('..//', NotesFormat.text), '...txt');
    expect(notesFileName('???', NotesFormat.text), 'notes.txt');
    expect(notesFileName('书' * 300, NotesFormat.markdown).length, 63);
  });
}
