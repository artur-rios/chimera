import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The list comparison page drawn from the shared pieces (plan Task 7):
/// what its behaviour tests (`app_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('list-compare-$name'));
  const sections = ['left-only', 'right-only', 'intersection'];

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    bool failing = false,
  }) => pumpLook(
    tester,
    failing
        ? ChimeraApp(
            localeTag: 'en',
            initialLocation: '/list/compare',
            listCompareLeftFilePicker: () async =>
                throw StateError('unreadable'),
          )
        : const ChimeraApp(localeTag: 'en', initialLocation: '/list/compare'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(control('left-input'), 'alpha\nbeta\nleft');
    await tester.enterText(control('right-input'), 'alpha\nbeta\nright');
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tapInView(tester, control('left-file'));
  }

  for (final brightness in Brightness.values) {
    testWidgets(
      'Given${brightness.name}Theme_WhenThePageIsOpen_ThenItIsAToolPageWhoseSubmitIsThePrimaryAction',
      (tester) async {
        await pumpPage(tester, brightness: brightness);

        expectToolPage(
          tester,
          submit: control('submit'),
          first: control('left-input'),
        );
      },
    );
  }

  testWidgets('GivenAWideWindow_WhenThePageIsOpen_ThenItKeepsItsCapOf960', (
    tester,
  ) async {
    await pumpPage(tester, size: const Size(1440, 900));

    expect(
      tester.getTopRight(control('right-input')).dx -
          tester.getTopLeft(control('left-input')).dx,
      BifrostSizes.readingMax,
    );
  });

  // Two columns from 720 px of content (a 768 px window, less its two
  // 24 px insets), one below.
  for (final (width, columns) in [(767.0, 1), (768.0, 2), (1440.0, 2)]) {
    testWidgets(
      'GivenAWindowOf${width.toInt()}_WhenThePageIsOpen_ThenItsListsSitIn${columns}Columns',
      (tester) async {
        await pumpPage(tester, size: Size(width, 1024));

        final left = tester.getRect(control('left-input'));
        final right = tester.getRect(control('right-input'));
        expect(left.top == right.top, columns == 2);
        expect(
          tester.getRect(control('case')).top ==
              tester.getRect(control('duplicates')).top,
          columns == 2,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'GivenAResult_WhenItIsShown_ThenEachSetSitsInAResultPanelWithItsLinesInTheMono',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);

      for (final section in sections) {
        expectInPanel(
          tester,
          region: control('$section-semantics'),
          output: control(section),
        );
        expectMono(tester, control('$section-count'), mono: false);
        final panel = find.ancestor(
          of: control(section),
          matching: find.byType(ResultPanel),
        );
        final heading = find
            .descendant(of: panel, matching: find.byType(Text))
            .first;
        // The heading and its count read as one block (the recipe's
        // `list_compare:382`, 4 px), then the lines follow at 8.
        expect(
          tester.getTopLeft(control('$section-count')).dy -
              tester.getBottomLeft(heading).dy,
          BifrostSpace.s4,
          reason: section,
        );
        expect(
          tester.getTopLeft(control(section)).dy -
              tester.getBottomLeft(control('$section-count')).dy,
          BifrostSpace.s8,
          reason: section,
        );
      }
      expectMono(tester, control('equal'), mono: false);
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
        'left-input',
        'right-input',
        'case',
        'whitespace',
        'duplicates',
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
          await expectReachable(tester, control('save'));
          await expectReachable(tester, control('left-only'));
          await expectReachable(tester, control('equal'));
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }
}
