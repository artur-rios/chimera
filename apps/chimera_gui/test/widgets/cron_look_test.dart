import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The cron page drawn from the shared pieces (plan Task 7): what its
/// behaviour tests (`app_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('cron-$name'));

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
      initialLocation: '/cron/parse',
      cronFilePicker: failing
          ? () async => throw StateError('unreadable')
          : null,
    ),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(control('expression'), '0 9 * * MON-FRI');
    await tester.enterText(control('time-zone'), 'UTC');
    await tester.enterText(control('count'), '2');
    await tester.enterText(control('reference'), '2026-01-05T12:00:00Z');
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
          first: control('expression'),
        );
      },
    );
  }

  testWidgets(
    'GivenAResult_WhenItIsShown_ThenItSitsInAResultPanelUnderItsHeadingWithTheOccurrencesInTheMono',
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
      // The schedule line is the result's heading: one voice, the
      // expression included, in the heading's face, size and weight.
      final heading = find.text('Cron schedule: 0 9 * * 1-5');
      final headingStyle = Theme.of(tester.element(heading))
          .textTheme
          .titleMedium!;
      final drawn = tester.widget<RichText>(
        find.descendant(of: heading, matching: find.byType(RichText)),
      );
      final runs = <TextStyle>[];
      drawn.text.visitChildren((span) {
        if (span is TextSpan && (span.text ?? '').isNotEmpty) {
          runs.add(drawn.text.style!.merge(span.style));
        }
        return true;
      });
      expect(runs, isNotEmpty);
      for (final run in runs) {
        expect(run.fontFamily, headingStyle.fontFamily);
        expect(run.fontSize, headingStyle.fontSize);
        expect(run.fontWeight, headingStyle.fontWeight);
      }
      expectMonoValue(
        tester,
        find.text('Previous: 2026-01-05T09:00:00.000+00:00'),
        '2026-01-05T09:00:00.000+00:00',
      );
      for (final next in [
        '2026-01-06T09:00:00.000+00:00',
        '2026-01-07T09:00:00.000+00:00',
      ]) {
        expectMonoValue(tester, find.text('Next: $next'), next);
      }
      expectMono(tester, find.text('Time zone: UTC'), mono: false);
      expectMono(tester, find.textContaining('Explanation: '), mono: false);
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
      for (final name in ['expression', 'time-zone', 'count', 'reference'])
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
          await expectReachable(
            tester,
            find.text('Next: 2026-01-07T09:00:00.000+00:00'),
          );
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }
}
