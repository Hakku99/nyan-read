/// How a title is set on the label of a cloth cover (AGENTS.md §4.3).
///
/// Chinese titles of up to 14 characters stand upright in one or two [columns];
/// anything else lies flat as [body] with its [volume] on a line of its own.
class NyanCoverLabel {
  const NyanCoverLabel._({this.columns = const [], this.body = '', this.volume});

  /// Right to left, as they are read.
  final List<String> columns;
  final String body;
  final String? volume;

  bool get isVertical => columns.isNotEmpty;

  static final _han = RegExp(r'^\p{Script=Han}+$', unicode: true);
  static final _volume = RegExp(
    r'\s*(第\s*[0-9〇零一二三四五六七八九十百]+\s*[卷部冊册集季篇]'
    r'|(?:vol|volume|book|part)\b\.?\s*\d+'
    r'|[(（][上中下][)）])$',
    caseSensitive: false,
  );
  static final _tail = RegExp(r'[\s，,、：:；;。.—–-]+$');
  static final _lastWord = RegExp(r'\s[^\s\u2E80-\uFFFF]*$');
  static final _lastClause = RegExp(r'[，,、：:；;。][^，,、：:；;。]{0,6}$');

  factory NyanCoverLabel.of(String title) {
    final text = title.trim();
    final runes = text.runes.toList();
    if (runes.length <= 14 && _han.hasMatch(text)) {
      if (runes.length <= 7) return NyanCoverLabel._(columns: [text]);
      final half = (runes.length + 1) ~/ 2;
      return NyanCoverLabel._(columns: [
        String.fromCharCodes(runes.take(half)),
        String.fromCharCodes(runes.skip(half)),
      ]);
    }

    final match = _volume.firstMatch(text);
    // A title that is nothing but its volume stays whole.
    final volume = match == null || match.start == 0 ? null : match.group(1);
    final body = volume == null ? text : text.substring(0, match!.start);
    return NyanCoverLabel._(
      body: _shorten(body, volume == null ? 24 : 18),
      volume: volume,
    );
  }

  /// Cuts [text] to [limit] full-width characters, at a pause if one is near.
  static String _shorten(String text, double limit) {
    var width = 0.0;
    final kept = <int>[];
    for (final rune in text.runes) {
      width += rune < 0x2E80 ? 0.55 : 1;
      if (width > limit) {
        final cut = String.fromCharCodes(kept);
        return '${cut.replaceFirst(_lastWord, '').replaceFirst(_lastClause, '').replaceFirst(_tail, '')}…';
      }
      kept.add(rune);
    }
    return text;
  }
}
