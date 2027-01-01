import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/ui/components/nyan_cover_label.dart';

void main() {
  test('Chinese titles stand in one column up to 7, in two up to 14', () {
    expect(NyanCoverLabel.of('长夜行舟').columns, ['长夜行舟']);
    expect(NyanCoverLabel.of('一二三四五六七').columns, ['一二三四五六七']);
    expect(NyanCoverLabel.of('一二三四五六七八').columns, ['一二三四', '五六七八']);
    // The longer half comes first.
    expect(NyanCoverLabel.of('一二三四五六七八九').columns, ['一二三四五', '六七八九']);
    expect(NyanCoverLabel.of('一二三四五六七八九十甲乙丙丁').columns.length, 2);
    expect(NyanCoverLabel.of('一二三四五六七八九十甲乙丙丁戊').isVertical, isFalse);
  });

  test('characters outside the basic plane count as one', () {
    expect(NyanCoverLabel.of('𠮷𠮷𠮷𠮷𠮷𠮷𠮷').columns, ['𠮷𠮷𠮷𠮷𠮷𠮷𠮷']);
    expect(NyanCoverLabel.of('𠮷𠮷𠮷𠮷𠮷𠮷𠮷𠮷').columns, ['𠮷𠮷𠮷𠮷', '𠮷𠮷𠮷𠮷']);
  });

  test('other characters lay the title flat', () {
    for (final title in ['三体2', '你好，世界', 'Walden', '山 海', '']) {
      expect(NyanCoverLabel.of(title).isVertical, isFalse, reason: title);
      expect(NyanCoverLabel.of(title).body, title);
    }
  });

  test('the volume gets its own line', () {
    for (final (title, body, volume) in [
      ('云上手记 第3卷', '云上手记', '第3卷'),
      ('The Quiet River Vol. 12', 'The Quiet River', 'Vol. 12'),
      ('平凡的世界（上）', '平凡的世界', '（上）'),
    ]) {
      final label = NyanCoverLabel.of(title);
      expect((label.body, label.volume), (body, volume));
    }
    expect(NyanCoverLabel.of('第 3 卷').volume, isNull);
  });

  test('a long title loses its middle and keeps its volume whole', () {
    final label = NyanCoverLabel.of('大明王朝的最后七十二个小时：一部宫廷档案的整理与考证 第十二卷');
    expect(label.body, '大明王朝的最后七十二个小时…');
    expect(label.volume, '第十二卷');

    final english = NyanCoverLabel.of('${'word ' * 30}Vol. 4');
    expect(english.body.length, lessThan(40));
    expect(english.body, endsWith('d…'));
    expect(english.volume, 'Vol. 4');
  });
}
