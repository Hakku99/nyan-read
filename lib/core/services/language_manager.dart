import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageManager extends ChangeNotifier {
  Locale _locale = const Locale('en');

  static const traditionalChinese =
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');

  Locale get locale => _locale;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString('language_code');
    _locale = savedCode != null
        ? _parse(savedCode)
        : matchSystem(PlatformDispatcher.instance.locales);
    notifyListeners();
  }

  /// The user's most preferred system language the app has; English if none.
  @visibleForTesting
  static Locale matchSystem(List<Locale> preferred) {
    for (final locale in preferred) {
      switch (locale.languageCode) {
        case 'en':
          return const Locale('en');
        case 'zh':
          // Not every platform reports a script, so the region decides then.
          final traditional = locale.scriptCode == null
              ? const {'TW', 'HK', 'MO'}.contains(locale.countryCode)
              : locale.scriptCode == 'Hant';
          return traditional ? traditionalChinese : const Locale('zh');
      }
    }
    return const Locale('en');
  }

  Future<void> setLocale(Locale newLocale) async {
    if (_locale == newLocale) return;
    _locale = newLocale;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', newLocale.toLanguageTag());
  }

  /// `en`, `zh` or `zh-Hant`.
  static Locale _parse(String tag) {
    final parts = tag.split('-');
    return Locale.fromSubtags(
      languageCode: parts.first,
      scriptCode: parts.length > 1 ? parts[1] : null,
    );
  }
}
