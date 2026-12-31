import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/core/services/reader_preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('defaults to up-down page turn mode', () async {
    SharedPreferences.setMockInitialValues({});
    final service = ReaderPreferencesService();

    await service.initialize();

    expect(service.pageTurnMode, PageTurnMode.swipe);
  });

  Object typography(ReaderPreferencesService prefs) => (
        prefs.fontSize,
        prefs.lineHeight,
        prefs.useSerif,
        prefs.marginOffset,
        prefs.paragraphSpacing,
        prefs.firstLineIndent,
        prefs.justify,
      );
  const defaults = (18.0, 1.75, false, 0.0, 0.6, true, true);

  test('a book starts indented and justified at a comfortable line height',
      () async {
    SharedPreferences.setMockInitialValues({});
    final service = ReaderPreferencesService();
    await service.initialize();
    expect(typography(service), defaults);
  });

  test('choices made before the defaults changed are kept', () async {
    SharedPreferences.setMockInitialValues({
      'reader_line_height': 1.5,
      'reader_first_line_indent': false,
    });
    final service = ReaderPreferencesService();
    await service.initialize();
    expect(service.lineHeight, 1.5);
    expect(service.firstLineIndent, isFalse);
    expect(service.justify, isTrue);
  });

  test('resetting the text covers every option, notifies once and lasts',
      () async {
    SharedPreferences.setMockInitialValues({
      'reader_font_size': 25.0,
      'reader_line_height': 2.05,
      'reader_use_serif': true,
      'reader_margin_offset': 12.0,
      'reader_paragraph_spacing': 1.2,
      'reader_first_line_indent': false,
      'reader_justify': false,
      'reader_warmth': 0.4,
    });
    final service = ReaderPreferencesService();
    await service.initialize();
    var notified = 0;
    service.addListener(() => notified++);

    service.resetTextToDefaults();
    expect(typography(service), defaults);
    expect(notified, 1);

    await service.flushPendingWrites();
    final reloaded = ReaderPreferencesService();
    await reloaded.initialize();
    expect(typography(reloaded), defaults);
    expect(reloaded.warmth, 0.4);
  });

  test('persists page turn mode selection', () async {
    SharedPreferences.setMockInitialValues({});
    final service = ReaderPreferencesService();
    await service.initialize();

    await service.setPageTurnMode(PageTurnMode.tap);
    await service.flushPendingWrites();

    final reloaded = ReaderPreferencesService();
    await reloaded.initialize();

    expect(reloaded.pageTurnMode, PageTurnMode.tap);
  });
}
