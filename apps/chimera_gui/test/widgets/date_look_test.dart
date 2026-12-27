import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The date page drawn from the shared pieces (plan Task 7): what its
/// behaviour tests (`app_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('date-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    bool failing = false,
  }) => pumpLook(
    tester,
    ChimeraApp(
      localeTag: 'en',
      initialLocation: '/date/convert',
      dateFilePicker: failing
          ? () async => throw StateError('unreadable')
          : null,
    ),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(control('value'), '2026-01-15T12:30:45Z');
    await tester.enterText(control('target-time-zone'), 'America/Sao_Paulo');
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tapInView(tester, control('file'));
  }

  for (final brightness in Brightness.values) {
    testWidgets(
      'Given${brightness.name}Theme_WhenThePageIsOpen_ThenItIsAToolPageWhoseSubmitIsThePrimaryAction',
      (tester) async {
        await pumpPage(tester, brightness: brightness);

        expectToolPage(
          tester,
          submit: control('submit'),
          first: control('value'),
        );
      },
    );
  }

  testWidgets(
    'GivenAResult_WhenItIsShown_ThenItSitsInAResultPanelWithTheValuesInTheMono',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);

      final panel = find.ancestor(
        of: control('result'),
        matching: find.byType(ResultPanel),
      );
      expect(panel, findsOneWidget);
      expect(
        find.ancestor(
          of: panel,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.liveRegion == true,
          ),
        ),
        findsOneWidget,
        reason: 'the panel is inside the result region, not around it',
      );
      expectMonoValue(
        tester,
        find.text('Converted value: 2026-01-15T09:30:45.000-03:00'),
        '2026-01-15T09:30:45.000-03:00',
      );
      expectMonoValue(
        tester,
        find.text('UTC instant: 2026-01-15T12:30:45.000Z'),
        '2026-01-15T12:30:45.000Z',
      );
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

    expectThemeBorders(tester, {
      for (final name in [
        'value',
        'source-representation',
        'source-time-zone',
        'target-representation',
        'target-time-zone',
      ])
        name: control(name),
    });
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
          await expectReachable(tester, control('result'));
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }
}
