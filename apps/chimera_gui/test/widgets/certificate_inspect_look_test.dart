import 'dart:io';

import 'package:chimera_gui/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The certificate inspection page drawn from the shared pieces (plan Task 6):
/// what its behaviour tests (`certificate_inspect_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('certificate-inspect-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) => pumpLook(
    tester,
    const ChimeraApp(initialLocation: '/certificate/inspect'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(
      control('input'),
      File('../../tests/fixtures/certificates/certificate.pem')
          .readAsStringSync(),
    );
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tester.enterText(control('input'), 'This is not a certificate.');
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
    'GivenAResult_WhenItIsShown_ThenItSitsInAResultPanelUnderItsHeading',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);

      expectInPanel(
        tester,
        region: control('result-semantics'),
        output: control('result'),
      );
      expectHeadingGap(tester, control('result'));
    },
  );

  testWidgets(
    'GivenAFailure_WhenItIsShown_ThenItIsAFailureLineAroundThePagesOwnWords',
    (tester) async {
      await pumpPage(tester);
      await showFailure(tester);

      expectFailureLine(tester, control('error'));
    },
  );

  testWidgets('GivenTheInputs_WhenDrawn_ThenTheThemeDrawsTheirOutline', (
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
          await showResult(tester);
          await expectReachable(tester, control('copy'));
          await expectReachable(tester, control('result'));
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }

  // The behaviour tests run the tap-target guideline in the 800 by 600
  // window, where the 96 px bar now leaves the last buttons cut at the
  // window's bottom edge: here every target is whole, so each is measured.
  testWidgets(
    'GivenATallWindow_WhenAResultIsShown_ThenEveryControlIsWholeAndTheTapTargetGuidelinesPass',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await pumpPage(tester, size: const Size(800, 1200));
        await showResult(tester);

        expectWholeInView(tester, {
          for (final name in [
            'file',
            'paste',
            'input',
            'submit',
            'result-semantics',
            'copy',
          ])
            name: control(name),
        });
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    },
  );

  for (final textScale in [1.0, 2.0]) {
    testWidgets(
      'GivenText${textScale}x_WhenAResultIsShown_ThenTheCopyButtonIsATouchTarget',
      (tester) async {
        await pumpPage(
          tester,
          size: const Size(320, 568),
          textScale: textScale,
        );
        await showResult(tester);

        await tester.ensureVisible(control('copy'));
        expectTouchSize(tester, control('copy'), reason: 'copy');
      },
    );
  }
}
