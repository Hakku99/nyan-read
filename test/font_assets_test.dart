import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The serif fonts once shipped as saved GitHub web pages; Flutter only warned
/// and fell back to sans. Every font pubspec bundles must be a real font.
void main() {
  test('every bundled font file has a font header', () {
    final paths = RegExp(r'asset:\s*(assets/fonts/\S+)')
        .allMatches(File('pubspec.yaml').readAsStringSync())
        .map((m) => m.group(1)!)
        .toList();
    expect(paths, hasLength(5));

    for (final path in paths) {
      final header = File(path).openSync();
      final bytes = header.readSync(4);
      header.closeSync();
      final isTrueType = bytes[0] == 0 && bytes[1] == 1;
      final isOpenType = String.fromCharCodes(bytes) == 'OTTO';
      expect(isTrueType || isOpenType, isTrue, reason: path);
    }
  });
}
