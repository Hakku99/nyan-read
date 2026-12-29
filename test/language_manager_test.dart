import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/language_manager.dart';
import 'package:nyan_read/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<Locale> restart() async {
    final manager = LanguageManager();
    await manager.init();
    return manager.locale;
  }

  test('the chosen script survives a restart; older values still load',
      () async {
    SharedPreferences.setMockInitialValues({});
    expect(await restart(), const Locale('en'));
    for (final locale in [
      LanguageManager.traditionalChinese,
      const Locale('zh'),
    ]) {
      await LanguageManager().setLocale(locale);
      expect(await restart(), locale);
    }
    expect(AppLocalizations.supportedLocales,
        contains(LanguageManager.traditionalChinese));
    expect(
        lookupAppLocalizations(LanguageManager.traditionalChinese)
            .continueReading,
        '繼續閱讀');
    expect(lookupAppLocalizations(const Locale('zh')).continueReading, '继续阅读');
  });

  test('without a choice the app follows the system languages', () {
    Locale match(List<Locale> system) => LanguageManager.matchSystem(system);
    const hant = LanguageManager.traditionalChinese;
    expect(match(const [Locale('zh', 'CN')]), const Locale('zh'));
    expect(match(const [Locale('zh', 'TW')]), hant);
    expect(
        match(const [
          Locale.fromSubtags(
              languageCode: 'zh', scriptCode: 'Hans', countryCode: 'HK')
        ]),
        const Locale('zh'));
    expect(match(const [hant]), hant);
    expect(match(const [Locale('fr'), Locale('zh', 'HK')]), hant);
    expect(match(const [Locale('en', 'GB'), Locale('zh')]), const Locale('en'));
    expect(match(const [Locale('fr')]), const Locale('en'));
  });
}
