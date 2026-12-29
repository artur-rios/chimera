import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:chimera_gui/tool_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The JSON array to table page drawn from the shared pieces (plan Task 7):
/// what its behaviour tests (`app_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('json-table-$name'));

  const wide =
      '[{"identifier":"a1b2c3d4e5","name":"Ada Lovelace",'
      '"email":"ada@example.com","city":"London",'
      '"country":"United Kingdom","language":"en-GB"},'
      '{"identifier":"f6g7h8i9j0","name":"Lin Recife",'
      '"email":"lin@example.com","city":"Recife",'
      '"country":"Brazil","language":"pt-BR"}]';

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) => pumpLook(
    tester,
    const ChimeraApp(localeTag: 'en', initialLocation: '/json/array-to-table'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> submit(WidgetTester tester, String source) async {
    await tester.enterText(control('input'), source);
    await tapInView(tester, control('submit'));
  }

  /// [result] sits in a [ResultPanel], and the panel inside the result's
  /// live region (not around it).
  void expectPanelInRegion(WidgetTester tester, Finder result) {
    final panel = find.ancestor(of: result, matching: find.byType(ResultPanel));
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

  testWidgets(
    'GivenATable_WhenItIsShown_ThenItSitsInAResultPanelWithItsCellsInTheMono',
    (tester) async {
      await pumpPage(tester);
      await tester.tap(control('row-numbers'));
      await submit(tester, wide);

      expectPanelInRegion(tester, control('result'));
      for (final cell in ['Ada Lovelace', 'ada@example.com', 'en-GB', '1']) {
        expectMono(tester, find.text(cell));
      }
    },
  );

  testWidgets(
    'GivenATable_WhenItIsShown_ThenItsHeadersAreInTheThemesLabelStyleInTheTextFace',
    (tester) async {
      await pumpPage(tester);
      await submit(tester, wide);

      final theme = Theme.of(tester.element(control('result')));
      final label = theme.textTheme.labelSmall!;
      for (final header in ['identifier', 'country']) {
        expect(tester.widget<Text>(find.text(header)).style, isNull);
        final drawn = tester
            .widget<RichText>(
              find.descendant(
                of: find.text(header),
                matching: find.byType(RichText),
              ),
            )
            .text
            .style!;
        expect(drawn.fontFamily, isNot(BifrostTextStyles.mono.fontFamily));
        expect(drawn.fontFamily, label.fontFamily, reason: header);
        expect(drawn.fontSize, label.fontSize, reason: header);
        expect(drawn.fontWeight, label.fontWeight, reason: header);
        expect(drawn, theme.dataTableTheme.headingTextStyle, reason: header);
      }
    },
  );

  for (final (name, source, words) in [
    ('NoRows', '[]', 'The array contains no rows.'),
    ('NoColumns', '[{}]', 'The array contains no columns. Row count: 1'),
  ]) {
    testWidgets(
      'Given${name}_WhenTheResultIsShown_ThenItsWordsSitInAResultPanelInTheTextFace',
      (tester) async {
        await pumpPage(tester);
        await submit(tester, source);

        expect(find.text(words), findsOneWidget);
        expectPanelInRegion(tester, control('result'));
        expectMono(tester, control('result'), mono: false);
      },
    );
  }

  testWidgets(
    'GivenAWideTableAt320_WhenItIsScrolledSideways_ThenOnlyTheTableScrollsAndNothingOverflows',
    (tester) async {
      await pumpPage(tester, size: const Size(320, 568));
      await submit(tester, wide);
      await tester.ensureVisible(control('result'));
      await tester.pumpAndSettle();

      final table = find.descendant(
        of: control('result'),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(table.first).position;
      expect(position.axis, Axis.horizontal);
      expect(position.maxScrollExtent, greaterThan(0), reason: 'wider');

      await tester.drag(control('result'), const Offset(-300, 0));
      await tester.pumpAndSettle();

      expect(position.pixels, greaterThan(0), reason: 'the table scrolled');
      final page = find
          .descendant(
            of: find.byType(ToolPage),
            matching: find.byType(Scrollable),
          )
          .first;
      expect(tester.state<ScrollableState>(page).position.axis, Axis.vertical);
      expect(
        [
          for (final scrollable in tester.stateList<ScrollableState>(
            find.ancestor(
              of: control('result'),
              matching: find.byType(Scrollable),
            ),
          ))
            scrollable.position.axis,
        ],
        [Axis.vertical],
        reason: 'the page around the table scrolls only down',
      );
      final panel = tester.getRect(
        find.ancestor(
          of: control('result'),
          matching: find.byType(ResultPanel),
        ),
      );
      expect(panel.left, greaterThanOrEqualTo(0));
      expect(panel.right, lessThanOrEqualTo(320));
      expect(
        tester.getRect(control('input')).width,
        panel.width,
        reason: 'the panel is as wide as the page content, not the table',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'GivenAFailure_WhenItIsShown_ThenItIsAFailureLineAroundThePagesOwnWords',
    (tester) async {
      await pumpPage(tester);
      await submit(tester, '[false]');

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
        await pumpPage(tester, size: const Size(320, 568), textScale: 2);
        if (state == 'result') {
          await submit(tester, wide);
          await expectReachable(tester, control('result'));
        } else {
          await submit(tester, '[false]');
          await expectReachable(tester, control('error'));
        }
      },
    );
  }
}
