import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The JSON array to CSV page drawn from the shared pieces (plan Task 7): what
/// its behaviour tests (`app_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('json-csv-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) => pumpLook(
    tester,
    const ChimeraApp(localeTag: 'en', initialLocation: '/json/array-to-csv'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(
      control('input'),
      '[{"name":"Ada","city":"London"},{"name":"Lin","city":"Recife"}]',
    );
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tester.enterText(control('input'), '{"name":');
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

  testWidgets('GivenAWideWindow_WhenThePageIsOpen_ThenItKeepsItsCapOf960', (
    tester,
  ) async {
    await pumpPage(tester, size: const Size(1440, 900));

    expect(tester.getSize(control('input')).width, BifrostSizes.readingMax);
  });

  testWidgets('GivenAResult_WhenItIsShown_ThenItSitsInAResultPanelInTheMono', (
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
    'GivenAnEmptyCsv_WhenItIsShown_ThenItsWordsSitInTheResultPanelInTheTextFace',
    (tester) async {
      await pumpPage(tester);
      await tester.enterText(control('input'), '[]');
      await tester.tap(control('headers'));
      await tapInView(tester, control('submit'));

      expect(find.text('The conversion produced empty CSV.'), findsOneWidget);
      expectInPanel(
        tester,
        region: control('result-semantics'),
        output: control('result'),
        mono: false,
      );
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

    expectThemeBorders(tester, {
      'input': control('input'),
      'delimiter': control('delimiter'),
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
          await expectReachable(tester, control('result'));
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }
}
