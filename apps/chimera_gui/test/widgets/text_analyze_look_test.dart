import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The text analysis page drawn from the shared pieces (plan Task 7): what
/// its behaviour tests (`app_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('text-analyze-$name'));
  const counts = ['characters', 'words', 'lines', 'bytes'];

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
            initialLocation: '/text/analyze',
            textAnalyzeFilePicker: () async => throw StateError('unreadable'),
          )
        : const ChimeraApp(localeTag: 'en', initialLocation: '/text/analyze'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(control('input'), 'Two words\nand école');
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
          first: control('input'),
        );
      },
    );
  }

  testWidgets(
    'GivenAResult_WhenItIsShown_ThenEachCountSitsInAResultPanelInTheTextFace',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);

      for (final count in counts) {
        expectInPanel(
          tester,
          region: control('result-semantics'),
          output: control(count),
          mono: false,
        );
      }
      expect(
        find.descendant(
          of: control('result-semantics'),
          matching: find.byType(ResultPanel),
        ),
        findsNWidgets(counts.length),
      );
    },
  );

  // Two columns from 520 px of content (a 552 px window, less its two
  // 16 px insets), one below.
  for (final (width, columns) in [(551.0, 1), (552.0, 2), (1440.0, 2)]) {
    testWidgets(
      'GivenAWindowOf${width.toInt()}_WhenAResultIsShown_ThenTheCountsSitIn${columns}Columns',
      (tester) async {
        await pumpPage(tester, size: Size(width, 1024));
        await showResult(tester);

        final characters = tester.getRect(control('characters'));
        final words = tester.getRect(control('words'));
        expect(words.top == characters.top, columns == 2);
        final panels = [
          for (final count in counts)
            tester.getRect(
              find.ancestor(
                of: control(count),
                matching: find.byType(ResultPanel),
              ),
            ),
        ];
        final content = tester.getRect(control('input'));
        expect(panels.first.left, content.left);
        expect(
          columns == 2 ? panels[1].right : panels.first.right,
          content.right,
          reason: 'the counts span the content',
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'GivenAFailure_WhenItIsShown_ThenItIsAFailureLineAroundThePagesOwnWords',
    (tester) async {
      await pumpPage(tester, failing: true);
      await showFailure(tester);

      expectFailureLine(tester, control('error'));
    },
  );

  testWidgets('GivenTheInput_WhenDrawn_ThenTheThemeDrawsItsOutline', (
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
          await expectReachable(tester, control('bytes'));
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }
}
