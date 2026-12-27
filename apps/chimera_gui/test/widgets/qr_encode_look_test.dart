import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The QR encoding page drawn from the shared pieces (plan Task 6): what its
/// behaviour tests (`qr_encode_test.dart`) do not pin. Its code, which had no
/// panel, now sits in one, and fits a 320 px window.
void main() {
  Finder control(String name) => find.byKey(Key('qr-encode-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) => pumpLook(
    tester,
    const ChimeraApp(initialLocation: '/qr/encode'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(control('input'), 'Chimera toolbox');
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tester.enterText(control('input'), 'x');
    await tester.enterText(control('size'), '10');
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

    expectInPanel(
      tester,
      region: control('result-semantics'),
      output: find
          .descendant(
            of: control('result-semantics'),
            matching: find.byType(Text),
          )
          .first,
      mono: false,
    );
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
      'correction': control('correction'),
      'size': control('size'),
      'margin': control('margin'),
      'foreground': control('foreground'),
      'background': control('background'),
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
          await expectReachable(
            tester,
            find
                .descendant(
                  of: control('result-semantics'),
                  matching: find.byType(Text),
                )
                .first,
          );
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }

  testWidgets(
    'GivenRoom_WhenTheCodeIsShown_ThenItsPreviewIs320PxSquareInThePanel',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);

      expect(tester.getSize(control('preview')), const Size(320, 320));
      expect(
        find.ancestor(
          of: control('preview'),
          matching: find.byType(ResultPanel),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'GivenANarrowWindow_WhenTheCodeIsShown_ThenItsPreviewIsAsWideAsThePanelAndSquare',
    (tester) async {
      await pumpPage(tester, size: const Size(320, 568), textScale: 2);
      await showResult(tester);
      await expectReachable(tester, control('preview'));
      final panel = find.ancestor(
        of: control('preview'),
        matching: find.byType(ResultPanel),
      );
      final preview = tester.getRect(control('preview'));

      expect(preview.width, lessThan(320));
      expect(preview.width, preview.height);
      expect(preview.left, greaterThanOrEqualTo(tester.getRect(panel).left));
      expect(preview.right, lessThanOrEqualTo(tester.getRect(panel).right));
    },
  );
}
