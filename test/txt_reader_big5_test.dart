import 'dart:typed_data';

import 'package:fast_gbk/fast_gbk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/modules/reader/reader_engine/txt/big5_codec.dart';
import 'package:nyan_read/modules/reader/reader_engine/txt/txt_reader.dart';

const _simplified =
    '第一章 起点。他推开门，看见院子里的老槐树还在，树下坐着一个陌生的年轻人，正在读一本旧书。风把书页吹得哗哗作响，他忽然想起许多年前的那个夏天。';
const _traditional =
    '第一章 起點。他推開門，看見院子裡的老槐樹還在，樹下坐著一個陌生的年輕人，正在讀一本舊書。風把書頁吹得嘩嘩作響，他忽然想起許多年前的那個夏天。';

/// [_traditional] encoded by Python's cp950, as Windows would save it.
const _big5Hex =
    'b2c4a440b3b920b05fc249a143a54cb1c0b67daaf9a141acdda8a3b07ca46cb8ccaabaa6d1ba69bef0c1d9a662a141bef0a455a7a4b5dba440add3adafa5cdaabaa67ebbb4a448a141a5bfa662c5aaa440a5bbc2c2aed1a143adb7a7e2aed1adb6a76ab16fbc4dbc4da740c554a141a54ca9bfb54db751b05fb35ca668a67eab65aabaa8baadd3ae4ca4d1a143';

Uint8List _bytes(String hex) => Uint8List.fromList([
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);

void main() {
  test('Big5 text decodes to the original characters', () {
    expect(decodeTxtBytesForParse(_bytes(_big5Hex)), _traditional);
  });

  test('GBK text, simplified or traditional, is never taken for Big5', () {
    for (final text in [_simplified, _traditional]) {
      final bytes = Uint8List.fromList(gbk.encode(text));
      expect(looksLikeBig5(bytes), isFalse);
      expect(decodeTxtBytesForParse(bytes), text);
    }
  });

  test('a truncated last character does not fail the book', () {
    final bytes = _bytes(_big5Hex);
    final cut = Uint8List.sublistView(bytes, 0, bytes.length - 1);
    expect(decodeBig5(cut), endsWith('\uFFFD'));
  });
}
