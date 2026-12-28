import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:bifrost_ui/testing.dart';
import 'package:chimera_gui/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The smallest window the native integration tests run in: the Windows
/// runner's, 1028 x 681 logical pixels (the Linux runner's is 1280 x 720).
/// Some of their taps scroll to the control first (`ensureVisible`); the
/// others tap where it is, so it must be inside this window at that moment.
/// Once one was not: the redesign's taller page bar pushed the cipher
/// pages' Save under the window's bottom edge, and only the Windows job,
/// which stops at its first failing file, saw it.
const Size _window = Size(1028, 681);

/// The room a tapped control keeps above the window's bottom edge: more
/// than one line of body text, so that a line that wraps on one platform
/// and not on another cannot push a control out of the window.
const double _room = BifrostSpace.s24;

/// One page as its native integration test drives it: [app] opens it in a
/// language, [reach] brings it to the state the test reaches, and the test
/// then taps [taps] (the ends of the page's Keys, after [prefix]) one after
/// the other, without scrolling. Each is measured at the moment it is
/// tapped, which a tap before it can change (Copy shows a notice above the
/// result, which moves Save down).
final class _Flow {
  const _Flow(this.prefix, this.app, this.reach, this.taps);

  final String prefix;
  final ChimeraApp Function(String locale) app;
  final Future<void> Function(WidgetTester tester, _Flow flow, String locale)
  reach;
  final List<String> taps;

  Finder control(String name) => find.byKey(Key('$prefix-$name'));

  /// The page's name in a test's name: `cipher-decode` is `CipherDecode`.
  String get name => [
    for (final word in prefix.split('-'))
      '${word[0].toUpperCase()}${word.substring(1)}',
  ].join();
}

/// A cipher page's happy path (`integration_test/cipher_*_test.dart`):
/// text, the Vigenère cipher and its key; then it taps submit, Copy and
/// Save.
Future<void> _cipher(WidgetTester tester, _Flow flow, String locale) async {
  await tester.enterText(flow.control('input'), 'Attack!');
  await _select(
    tester,
    flow.control('cipher'),
    locale == 'en' ? 'Vigenere' : 'Vigen\u00E8re',
  );
  await tester.enterText(flow.control('key'), 'LEMON');
}

/// Base64 decoding's text path (`app_test.dart`): text; then submit, Copy
/// and Save.
Future<void> _base64Text(WidgetTester tester, _Flow flow, String locale) =>
    tester.enterText(flow.control('input'), 'T2zDoSDwn5GL');

/// Base64 encoding's binary path (`app_test.dart`): a file; then submit,
/// Copy and Save.
Future<void> _base64File(WidgetTester tester, _Flow flow, String locale) async {
  await tester.tap(flow.control('file'));
  await tester.pumpAndSettle();
}

/// SQL formatting (`app_test.dart`): a query; then submit.
Future<void> _sql(WidgetTester tester, _Flow flow, String locale) =>
    tester.enterText(
      flow.control('input'),
      'select name,language from developers where active=true',
    );

Future<void> _select(WidgetTester tester, Finder field, String label) async {
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _copied(String value) async {}

ChimeraApp _app(String locale, String route) =>
    ChimeraApp(localeTag: locale, initialLocation: route);

/// The pages where a native integration test taps a control low in the
/// window without scrolling to it. Taps that scroll first (`ensureVisible`)
/// and taps high on a page are not listed. Adding a page is one [_Flow]
/// entry, with a function that reaches the tested state when none here does.
final List<_Flow> _flows = [
  _Flow(
    'cipher-decode',
    (locale) => ChimeraApp(
      localeTag: locale,
      initialLocation: '/cipher/decode',
      cipherDecodeClipboardWriter: _copied,
    ),
    _cipher,
    ['submit', 'copy', 'save'],
  ),
  _Flow(
    'cipher-encode',
    (locale) => ChimeraApp(
      localeTag: locale,
      initialLocation: '/cipher/encode',
      cipherEncodeClipboardWriter: _copied,
    ),
    _cipher,
    ['submit', 'copy', 'save'],
  ),
  _Flow(
    'base64-decode',
    (locale) => ChimeraApp(
      localeTag: locale,
      initialLocation: '/base64/decode',
      base64DecodeClipboardWriter: _copied,
    ),
    _base64Text,
    ['submit', 'copy', 'save'],
  ),
  _Flow(
    'base64-encode',
    (locale) => ChimeraApp(
      localeTag: locale,
      initialLocation: '/base64/encode',
      base64EncodeFilePicker: () async => [0x00, 0xff],
      base64EncodeClipboardWriter: _copied,
    ),
    _base64File,
    ['submit', 'copy', 'save'],
  ),
  _Flow('sql-format', (locale) => _app(locale, '/sql/format'), _sql, [
    'submit',
  ]),
];

void main() {
  setUpAll(loadBifrostFonts);

  for (final flow in _flows) {
    for (final locale in ['en', 'pt-BR']) {
      testWidgets(
        'Given${flow.name}In${locale}AtTheWindowsRunnersWindow_WhenItsIntegrationTestTapsWithoutScrolling_ThenEachTargetIsWholeInTheWindowWithRoomToSpare',
        (tester) async {
          tester.view.physicalSize = _window;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(flow.app(locale));
          await tester.pumpAndSettle();
          await flow.reach(tester, flow, locale);

          final window = Offset.zero & _window;
          for (final (index, name) in flow.taps.indexed) {
            final target = flow.control(name);
            expect(target, findsOneWidget, reason: name);
            final rect = tester.getRect(target);
            final where = '$name at $rect, in $window';
            expect(rect.left, greaterThanOrEqualTo(window.left), reason: where);
            expect(rect.top, greaterThanOrEqualTo(window.top), reason: where);
            expect(rect.right, lessThanOrEqualTo(window.right), reason: where);
            expect(
              rect.bottom,
              lessThanOrEqualTo(window.bottom - _room),
              reason: '$where, with ${_room}px to spare',
            );
            expect(target.hitTestable(), findsOneWidget, reason: where);
            // The last tap's outcome (a save) is its integration test's.
            if (index < flow.taps.length - 1) {
              await tester.tap(target);
              await tester.pumpAndSettle();
            }
          }
        },
        variant: TargetPlatformVariant.only(TargetPlatform.windows),
      );
    }
  }
}
