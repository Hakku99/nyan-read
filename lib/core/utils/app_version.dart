import 'package:flutter/services.dart';

/// The version in pubspec.yaml, which is bundled for this: the build takes its
/// version from the same line, so the two cannot disagree.
Future<String> appVersion() async {
  final pubspec = await rootBundle.loadString('pubspec.yaml');
  return RegExp(r'^version:\s*([^\s+]+)', multiLine: true)
          .firstMatch(pubspec)
          ?.group(1) ??
      '';
}
