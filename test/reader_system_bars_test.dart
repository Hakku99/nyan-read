/// Hiding the system bars must not change the space the text gets: that would
/// re-paginate the book on every tap that shows the controls.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyan_read/modules/reader/widgets/reader_system_bars.dart';

void main() {
  late List<String> modes;
  late EdgeInsets body;
  late EdgeInsets chrome;

  setUp(() {
    modes = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setEnabledSystemUIMode') {
        modes.add('${call.arguments}');
      }
      return null;
    });
  });

  Future<void> pump(WidgetTester tester,
          {required bool hidden,
          required EdgeInsets insets,
          Size? size,
          bool immersive = false}) =>
      tester.pumpWidget(MediaQuery(
        data: MediaQueryData(
            size: size ?? const Size(400, 800),
            padding: insets,
            viewPadding: insets),
        child: ReaderSystemBars(
          hidden: hidden,
          immersive: immersive,
          child: Builder(builder: (context) {
            body = ReaderSystemBars.bodyInsetsOf(context);
            chrome = MediaQuery.paddingOf(context);
            return const SizedBox();
          }),
        ),
      ));

  const shown = EdgeInsets.only(top: 24, bottom: 48);

  testWidgets('the book underneath does not bring back what the new one hid',
      (tester) async {
    Future<void> pages({required bool below, bool? above}) =>
        tester.pumpWidget(Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(400, 800)),
            child: Stack(children: [
              for (final (key, hidden) in [('below', below), ('above', above)])
                if (hidden != null)
                  ReaderSystemBars(
                      key: ValueKey(key),
                      hidden: hidden,
                      immersive: true,
                      child: const SizedBox()),
            ]),
          ),
        ));

    await pages(below: true);
    await pages(below: true, above: true);
    await pages(below: false, above: true);
    expect(modes.last, contains('immersiveSticky'));
    await pages(below: false, above: false);
    expect(modes.last, contains('edgeToEdge'));
    // Back in the first book.
    await pages(below: true);
    expect(modes.last, contains('immersiveSticky'));
    await tester.pumpWidget(const SizedBox());
    expect(modes.last, contains('edgeToEdge'));
  });

  testWidgets('a book opened over another one gets the same text area',
      (tester) async {
    final areas = <String, EdgeInsets>{};
    Future<void> pages(EdgeInsets insets, {required bool second}) =>
        tester.pumpWidget(Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(
                size: const Size(400, 800),
                padding: insets,
                viewPadding: insets),
            child: Stack(children: [
              for (final key in ['below', if (second) 'above'])
                ReaderSystemBars(
                  key: ValueKey(key),
                  hidden: true,
                  immersive: true,
                  child: Builder(builder: (context) {
                    areas[key] = ReaderSystemBars.bodyInsetsOf(context);
                    return const SizedBox();
                  }),
                ),
            ]),
          ),
        ));

    await pages(shown, second: false);
    await pages(const EdgeInsets.only(top: 24), second: true);
    expect(areas['above'], areas['below']);
    expect(areas['above']!.bottom, ReaderSystemBars.immersiveBottom);
  });

  testWidgets('text area stays put while the bars come and go', (tester) async {
    await pump(tester, hidden: true, insets: shown);
    expect(modes.last, contains('immersiveSticky'));
    await pump(tester, hidden: true, insets: EdgeInsets.zero);
    expect(body, shown);
    await pump(tester, hidden: false, insets: EdgeInsets.zero);
    expect(modes.last, contains('edgeToEdge'));
    await pump(tester, hidden: false, insets: shown);
    expect((body, chrome), (shown, shown));
  });

  testWidgets('after a rotation late insets count, later bar changes do not',
      (tester) async {
    const land = Size(800, 400);
    const cutout = EdgeInsets.only(left: 30);
    await pump(tester, hidden: true, insets: shown);
    // The size arrives before the insets that belong to it.
    await pump(tester, hidden: true, insets: shown, size: land);
    await pump(tester, hidden: true, insets: cutout, size: land);
    expect(body, cutout);
    const landShown = EdgeInsets.only(left: 30, top: 24);
    await pump(tester, hidden: false, insets: landShown, size: land);
    expect((body, chrome), (cutout, landShown));
    await pump(tester, hidden: false, insets: shown);
    expect(body, shown);
  });

  testWidgets('immersive text uses the navigation bar\'s room, and stays put',
      (tester) async {
    const text = EdgeInsets.only(top: 24, bottom: 12);
    await pump(tester, hidden: true, insets: shown, immersive: true);
    expect(body, text);
    await pump(tester,
        hidden: true, insets: EdgeInsets.zero, immersive: true);
    expect(body, text);
    // The chrome still clears the bar it shows up with.
    await pump(tester, hidden: false, insets: shown, immersive: true);
    expect((body, chrome), (text, shown));
    // Turned off in the settings: back to the old margin.
    await pump(tester, hidden: false, insets: shown);
    expect(body, shown);
  });

  testWidgets('leaving the reader brings the bars back', (tester) async {
    await pump(tester, hidden: true, insets: shown);
    await tester.pumpWidget(const SizedBox());
    expect(modes.last, contains('edgeToEdge'));
  });
}
