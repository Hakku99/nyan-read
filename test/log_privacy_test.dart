/// AGENTS.md §2.2.4: an exception message can hold a path or a piece of the
/// book, so these modules log its type and show their own words.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exceptions are not printed or shown as they are', () {
    final printed = RegExp(
        r'debugPrint\((?:(?!\);).)*?\$(?:\{(?:e|error|err)\}|(?:e|error|err)\b)',
        dotAll: true);
    final shown = RegExp(r'\w+\((?:e|error|err)\.toString\(\)\)');
    for (final bad in [
      r"debugPrint('Failed: $e');",
      "debugPrint(\n  'Failed: \$error\\n\$stack');",
    ]) {
      expect(printed.hasMatch(bad), isTrue);
    }
    expect(printed.hasMatch(r"debugPrint('Failed: ${e.runtimeType}');"), isFalse);

    for (final module in ['reader', 'notes', 'bookmark', 'bookshelf', 'settings']) {
      for (final file in Directory('lib/modules/$module')
          .listSync(recursive: true)
          .whereType<File>()) {
        final source = file.readAsStringSync();
        expect(printed.stringMatch(source), isNull, reason: file.path);
        expect(shown.stringMatch(source), isNull, reason: file.path);
      }
    }
  });
}
