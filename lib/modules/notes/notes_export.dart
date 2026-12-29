import '../../core/models/highlight.dart';

enum NotesFormat {
  markdown('md', 'text/markdown'),
  text('txt', 'text/plain');

  const NotesFormat(this.extension, this.mimeType);
  final String extension;
  final String mimeType;
}

/// Writes [highlights] out for reading elsewhere, in book order (the page
/// lists them newest first). [placeOf] says where one is, [noteLabel] goes in
/// front of the reader's own words.
String formatNotes({
  required String bookTitle,
  required List<Highlight> highlights,
  required NotesFormat format,
  required String noteLabel,
  required String Function(Highlight) placeOf,
}) {
  final markdown = format == NotesFormat.markdown;
  final ordered = [...highlights]..sort((a, b) {
      final byParagraph = a.paragraphIndex.compareTo(b.paragraphIndex);
      return byParagraph != 0
          ? byParagraph
          : a.startOffset.compareTo(b.startOffset);
    });

  final out = StringBuffer(markdown ? '# $bookTitle\n' : '$bookTitle\n');
  for (final highlight in ordered) {
    final quote = highlight.selectedText.trim();
    final note = highlight.note?.trim() ?? '';
    final place = '${placeOf(highlight)} · ${_date(highlight.createdAt)}';
    out.write(markdown
        // Every line needs the mark, or the quote ends at the first break.
        ? '\n${quote.split('\n').map((line) => '> $line').join('\n')}\n'
        : '\n----\n\n$quote\n');
    if (note.isNotEmpty) {
      out.write(markdown ? '\n**$noteLabel** $note\n' : '\n$noteLabel $note\n');
    }
    out.write(markdown ? '\n*$place*\n' : '\n$place\n');
  }
  return out.toString();
}

String _date(DateTime d) => '${d.year}-${'${d.month}'.padLeft(2, '0')}-'
    '${'${d.day}'.padLeft(2, '0')}';

/// [title] as a file name every platform accepts.
String notesFileName(String title, NotesFormat format) {
  final safe = title
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  // File names are limited to 255 bytes; a CJK character takes three.
  final short = String.fromCharCodes(safe.runes.take(60));
  return '${short.isEmpty ? 'notes' : short}.${format.extension}';
}
