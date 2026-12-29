import 'package:chimera_gui/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The URL decoding page drawn from the shared pieces (plan Task 6): what
/// its behaviour tests (`url_decode_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('url-decode-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) => pumpLook(
    tester,
    ChimeraApp(
      initialLocation: '/url/decode',
      urlDecodeFilePicker: () async => const [0xc3, 0x28],
    ),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> decode(WidgetTester tester) async {
    await tester.enterText(control('input'), '%3C%26%41%F0%9F%99%82%253C');
    await tapInView(tester, control('submit'));
  }

  Future<void> fail(WidgetTester tester) async {
    await tapInView(tester, control('file'));
    await tapInView(tester, control('submit'));
  }

  for (final brightness in Brightness.values) {
    testWidgets(
      'Given${brightness.name}Theme_WhenThePageIsOpen_ThenItIsAToolPageWhoseSubmitIsThePrimaryAction',
      (tester) async {
        await pumpPage(tester, brightness: brightness);

        expectToolPage(
          tester,
          submit: control('submit'),
          first: control('input'),
        );
      },
    );
  }

  testWidgets(
    'GivenAResult_WhenItIsShown_ThenItSitsInAResultPanelInTheMonoUnderItsHeading',
    (tester) async {
      await pumpPage(tester);
      await decode(tester);

      expectInPanel(
        tester,
        region: control('result'),
        output: control('output'),
      );
      expectHeadingGap(tester, control('output'));
    },
  );

  testWidgets(
    'GivenAFailure_WhenItIsShown_ThenItIsAFailureLineAroundThePagesOwnWords',
    (tester) async {
      await pumpPage(tester);
      await fail(tester);

      expectFailureLine(tester, control('error'));
    },
  );

  testWidgets('GivenTheInput_WhenDrawn_ThenTheThemeDrawsItsOutline', (
    tester,
  ) async {
    await pumpPage(tester);

    expectThemeBorders(tester, {'input': control('input')});
  });

  for (final state in ['result', 'failure']) {
    testWidgets(
      'GivenNarrowLargeText_WhenThe${state}IsShown_ThenNothingOverflowsAndItIsReachable',
      (tester) async {
        await pumpPage(tester, size: const Size(320, 568), textScale: 2);
        if (state == 'result') {
          await decode(tester);
          await expectReachable(tester, control('save'));
          await expectReachable(tester, control('output'));
        } else {
          await fail(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }
}
