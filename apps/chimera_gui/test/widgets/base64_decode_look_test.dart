import 'package:bifrost_ui/testing.dart';
import 'package:chimera_gui/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The Base64 decoding page drawn from the shared pieces (plan Task 6): what its behaviour tests (in `app_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('base64-decode-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) => pumpLook(
    tester,
    const ChimeraApp(localeTag: 'en', initialLocation: '/base64/decode'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(control('input'), 'Q2hpbWVyYSB0b29sYm94');
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tester.enterText(control('input'), 'private-invalid%');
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
          await expectReachable(tester, control('save'));
          await expectReachable(tester, control('result'));
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }

  testWidgets(
    'GivenABinaryResult_WhenItIsShown_ThenItsByteCountStaysInTheTextFace',
    (tester) async {
      await pumpPage(tester);
      await tapInView(tester, control('mode-binary'));
      await tester.enterText(control('input'), 'Q2hpbWVyYSB0b29sYm94');
      await tapInView(tester, control('submit'));

      expectInPanel(
        tester,
        region: control('result-semantics'),
        output: control('result'),
        mono: false,
      );
    },
  );

  group('the output mode label and its two choices', () {
    // Measured with the faces the page is drawn in: the test font is wider.
    setUpAll(loadBifrostFonts);

    for (final (locale, label) in [
      ('en', 'Output mode'),
      ('pt-BR', 'Modo de sa\u00EDda'),
    ]) {
      for (final (size, textScale, beside) in [
        (const Size(360, 640), 1.0, true),
        (const Size(1028, 681), 1.0, true),
        (const Size(320, 568), 2.0, false),
      ]) {
        testWidgets(
          'Given${locale}At${size.width.toInt()}PxAndText${textScale}x_WhenThePageIsOpen_ThenTheLabelIs${beside ? 'BesideItsChoicesOnOneRow' : 'AboveItsChoices'}',
          (tester) async {
            await pumpLook(
              tester,
              ChimeraApp(localeTag: locale, initialLocation: '/base64/decode'),
              size: size,
              textScale: textScale,
            );

            final name = tester.getRect(find.text(label));
            final text = tester.getRect(control('mode-text'));
            final binary = tester.getRect(control('mode-binary'));
            final where = 'label $name, text $text, binary $binary';
            printOnFailure(where);
            if (beside) {
              expect(name.right, lessThan(text.left), reason: where);
              expect(text.right, lessThan(binary.left), reason: where);
              expect(name.center.dy, closeTo(text.center.dy, 1), reason: where);
              expect(binary.top, text.top, reason: where);
            } else {
              expect(
                text.top,
                greaterThanOrEqualTo(name.bottom),
                reason: where,
              );
              expect(
                binary.top,
                greaterThanOrEqualTo(name.bottom),
                reason: where,
              );
              expect(text.left, name.left, reason: where);
            }
          },
        );
      }
    }
  });
}
