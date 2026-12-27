import 'package:chimera_gui/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The cipher encoding page drawn from the shared pieces (plan Task 6): what
/// its behaviour tests (`cipher_encode_test.dart`) do not pin. Its buttons take
/// their touch size from the theme, and its affine fields fit a 320 px window.
void main() {
  Finder control(String name) => find.byKey(Key('cipher-encode-$name'));

  Future<void> select(WidgetTester tester, String name, String label) async {
    await tapInView(tester, control(name));
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) => pumpLook(
    tester,
    const ChimeraApp(initialLocation: '/cipher/encode'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(control('input'), 'Attack at dawn');
    await tester.enterText(control('shift'), '3');
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tester.enterText(control('input'), 'Attack at dawn');
    await select(tester, 'cipher', 'Vigenere');
    await tester.enterText(control('key'), 'K3Y');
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
      'input': control('input'),
      'cipher': control('cipher'),
      'policy': control('policy'),
      'shift': control('shift'),
    });
  });

  for (final state in ['result', 'failure']) {
    testWidgets(
      'GivenNarrowLargeText_WhenThe${state}IsShown_ThenNothingOverflowsAndItIsReachable',
      (tester) async {
        await pumpPage(tester, size: const Size(320, 568), textScale: 2);
        if (state == 'result') {
          await showResult(tester);
          await expectReachable(tester, control('save'));
          await expectReachable(tester, control('output'));
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }

  testWidgets(
    'GivenANarrowWindowAndLargeText_WhenAffineIsUsed_ThenItsTwoFieldsFitTheWindow',
    (tester) async {
      await pumpPage(tester, size: const Size(320, 568), textScale: 2);
      await tester.enterText(control('input'), 'Attack at dawn');
      await select(tester, 'cipher', 'Affine');
      await tester.enterText(control('a'), '5');
      await tester.enterText(control('b'), '8');
      await tapInView(tester, control('submit'));

      for (final name in ['a', 'b']) {
        await expectReachable(tester, control(name));
        expect(tester.getRect(control(name)).right, lessThanOrEqualTo(320));
      }
      await expectReachable(tester, control('output'));
    },
  );

  testWidgets('GivenAWideWindow_WhenAffineIsUsed_ThenItsFieldsKeepTheir300Px', (
    tester,
  ) async {
    await pumpPage(tester);
    await select(tester, 'cipher', 'Affine');

    expect(tester.getSize(control('a')).width, 300);
    expect(tester.getSize(control('b')).width, 300);
  });

  for (final textScale in [1.0, 2.0]) {
    testWidgets(
      'GivenText${textScale}x_WhenAResultIsShown_ThenEveryButtonIsATouchTarget',
      (tester) async {
        await pumpPage(
          tester,
          size: const Size(320, 568),
          textScale: textScale,
        );
        await showResult(tester);

        for (final name in ['file', 'paste', 'submit', 'copy', 'save']) {
          await tester.ensureVisible(control(name));
          expectTouchSize(tester, control(name), reason: name);
        }
      },
    );
  }
}
