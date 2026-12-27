import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The alphabet decoding page drawn from the shared pieces (plan Task 6): what
/// its behaviour tests (`alphabet_decode_test.dart`) do not pin. Its mapping
/// card is a result panel, and its buttons take their touch size from the
/// theme.
void main() {
  Finder control(String name) => find.byKey(Key('alphabet-decode-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) => pumpLook(
    tester,
    const ChimeraApp(initialLocation: '/alphabet/decode'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(control('input'), '... --- ...');
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tester.enterText(control('input'), '.-  -...');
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
      'alphabet': control('alphabet'),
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
    'GivenAResult_WhenItsMappingIsShown_ThenItIsAResultPanelWithItsSymbolsInTheMono',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);
      final panel = find.descendant(
        of: control('mapping'),
        matching: find.byType(ResultPanel),
      );
      final heading = find.descendant(of: panel, matching: find.byType(Text));
      final values = find.descendant(
        of: panel,
        matching: find.byType(SelectableText),
      );

      expect(panel, findsOneWidget);
      expect(find.byType(Card), findsNothing);
      expectHeadingGap(tester, heading.at(1));
      expectMono(tester, values.last);
      expectMono(tester, values.first, mono: false);
    },
  );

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
