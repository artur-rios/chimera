import 'dart:io';

import 'package:chimera_gui/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The QR decoding page drawn from the shared pieces (plan Task 6): what its
/// behaviour tests (`qr_decode_test.dart`) do not pin. Its result, which had no
/// panel, now sits in one.
void main() {
  Finder control(String name) => find.byKey(Key('qr-decode-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    bool failing = false,
  }) => pumpLook(
    tester,
    failing
        ? ChimeraApp(
            initialLocation: '/qr/decode',
            qrDecodeFilePicker: () async => const <int>[1, 2, 3],
          )
        : ChimeraApp(
            initialLocation: '/qr/decode',
            qrDecodeFilePicker: () async =>
                File('../../tests/fixtures/encoded/qr/unicode.png')
                    .readAsBytesSync(),
          ),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tapInView(tester, control('file'));
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tapInView(tester, control('file'));
    await tapInView(tester, control('submit'));
  }

  for (final brightness in Brightness.values) {
    testWidgets(
      'Given${brightness.name}ThemeAndAnImage_WhenThePageIsOpen_ThenItIsAToolPageWhoseSubmitIsThePrimaryAction',
      (tester) async {
        await pumpPage(tester, brightness: brightness);
        // The submit is enabled once an image is chosen.
        await tapInView(tester, control('file'));

        expectToolPage(
          tester,
          submit: control('submit'),
          first: control('file'),
        );
      },
    );
  }

  testWidgets('GivenAResult_WhenItIsShown_ThenItSitsInAResultPanel', (
    tester,
  ) async {
    await pumpPage(tester);
    await showResult(tester);

    expectInPanel(
      tester,
      region: control('result-semantics'),
      output: control('result'),
    );
  });

  testWidgets(
    'GivenAFailure_WhenItIsShown_ThenItIsAFailureLineAroundThePagesOwnWords',
    (tester) async {
      await pumpPage(tester, failing: true);
      await showFailure(tester);

      expectFailureLine(tester, control('error'));
    },
  );

  for (final state in ['result', 'failure']) {
    testWidgets(
      'GivenNarrowLargeText_WhenThe${state}IsShown_ThenNothingOverflowsAndItIsReachable',
      (tester) async {
        await pumpPage(
          tester,
          size: const Size(320, 568),
          textScale: 2,
          failing: state == 'failure',
        );
        if (state == 'result') {
          await showResult(tester);
          await expectReachable(tester, control('save'));
          await expectReachable(tester, control('result'));
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }
}
