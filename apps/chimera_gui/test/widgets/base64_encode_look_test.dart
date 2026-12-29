import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_utilities/chimera_utilities.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The Base64 encoding page drawn from the shared pieces (plan Task 6): what its behaviour tests (in `app_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('base64-encode-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    bool failing = false,
  }) => pumpLook(
    tester,
    failing
        ? const ChimeraApp(
            localeTag: 'en',
            initialLocation: '/base64/encode',
            base64EncodeService: Base64EncodeService(
              encoder: Base64ByteEncoder(maxInputBytes: 0),
            ),
          )
        : const ChimeraApp(localeTag: 'en', initialLocation: '/base64/encode'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(control('input'), 'Chimera toolbox');
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tester.enterText(control('input'), 'Chimera toolbox');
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
      await pumpPage(tester, failing: true);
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
            'input',
            'file',
            'paste',
            'submit',
            'result-semantics',
            'copy',
            'save',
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
}
