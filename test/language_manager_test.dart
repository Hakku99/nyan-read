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
}
