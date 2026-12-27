import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The JWT inspection page drawn from the shared pieces (plan Task 6): what its
/// behaviour tests (`jwt_inspect_test.dart`) do not pin. Its decoded parts,
/// which had no panel, now sit in one, and its untrusted notice, a failed
/// signature check, is a failure line.
void main() {
  Finder control(String name) => find.byKey(Key('jwt-inspect-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) => pumpLook(
    tester,
    const ChimeraApp(initialLocation: '/jwt/inspect'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(
      control('token'),
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI'
      '6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ.SflKxwRJSMeKKF2QT4fwpMeJf36POk6y'
      'JV_adQssw5c',
    );
    await tester.enterText(control('key'), 'not-the-signing-secret-0123456789');
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tester.enterText(control('token'), 'not-a-token');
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
          first: control('token'),
        );
      },
    );
  }

  testWidgets('GivenAResult_WhenItIsShown_ThenItSitsInAResultPanel', (
    tester,
  ) async {
    await pumpPage(tester);
    await showResult(tester);

    expectInPanel(tester, region: control('result'), output: control('output'));
  });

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

    expectThemeBorders(tester, {
      'token': control('token'),
      'key': control('key'),
    });
  });

  for (final state in ['result', 'failure']) {
    testWidgets(
      'GivenNarrowLargeText_WhenThe${state}IsShown_ThenNothingOverflowsAndItIsReachable',
      (tester) async {
        await pumpPage(tester, size: const Size(320, 568), textScale: 2);
        if (state == 'result') {
          await showResult(tester);
          await expectReachable(tester, control('copy'));
          await expectReachable(tester, control('output'));
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }

  testWidgets(
    'GivenAResult_WhenItIsShown_ThenTheHeaderIsInTheMonoAndTheVerificationInTheTextFace',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);
      final panel = find.descendant(
        of: control('result'),
        matching: find.byType(ResultPanel),
      );

      expectMono(
        tester,
        find.descendant(of: panel, matching: find.byType(SelectableText)).first,
      );
      expectMono(
        tester,
        find.descendant(
          of: panel,
          matching: find.text('Failed — decoded data is untrusted'),
        ),
        mono: false,
      );
    },
  );

  testWidgets(
    'GivenAnUntrustedToken_WhenInspected_ThenItsNoticeIsAFailureLineWithoutAWeight',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);

      expectFailureLine(tester, control('untrusted'));
    },
  );

  testWidgets(
    'GivenNarrowLargeText_WhenTheUntrustedNoticeIsShown_ThenNothingOverflowsAndItIsReachable',
    (tester) async {
      await pumpPage(tester, size: const Size(320, 568), textScale: 2);
      await showResult(tester);

      await expectReachable(tester, control('untrusted'));
      await expectReachable(tester, control('copy'));
    },
  );
}
