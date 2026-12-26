import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/semantics_summary.dart';

void main() {
  const host = Key('host');
  const inner = Key('inner');

  Future<void> pump(WidgetTester tester, ThemeData theme, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Semantics(
            key: host,
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [child],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Widget result() => Semantics(
    container: true,
    liveRegion: true,
    label: 'URL encoded result',
    value: 'URL encoding succeeded.',
    explicitChildNodes: true,
    child: const Text('https%3A%2F%2Fexample.com', key: inner),
  );

  BoxDecoration decorationOf(WidgetTester tester) =>
      tester
              .widget<Container>(
                find.descendant(
                  of: find.byType(ResultPanel),
                  matching: find.byType(Container),
                ),
              )
              .decoration!
          as BoxDecoration;

  for (final theme in [ChimeraTheme.light(), ChimeraTheme.dark()]) {
    final name = theme.brightness.name;

    testWidgets(
      'Given${name}Theme_WhenAResultPanelIsDrawn_ThenItsFillIsTheCardsAndItsEdgeTheOutline',
      (tester) async {
        await pump(tester, theme, ResultPanel(child: result()));
        final decoration = decorationOf(tester);
        final edge = (decoration.border! as Border).top;

        expect(decoration.color, theme.cardTheme.color);
        expect(edge.color, theme.colorScheme.outline);
        expect(edge.width, 1);
        expect(decoration.border, Border.all(color: theme.colorScheme.outline));
        expect(
          decoration.borderRadius,
          BorderRadius.circular(BifrostRadius.card),
        );
      },
    );

    testWidgets(
      'Given${name}Theme_WhenAResultPanelIsDrawn_ThenItsChildSitsInsideTheEdgeAndThePadding',
      (tester) async {
        await pump(tester, theme, ResultPanel(child: result()));
        final panel = tester.getRect(find.byType(ResultPanel));
        final child = tester.getRect(find.byKey(inner));

        expect(child.left - panel.left, BifrostSpace.s16 + 1);
        expect(child.top - panel.top, BifrostSpace.s16 + 1);
      },
    );
  }

  testWidgets(
    'GivenAResult_WhenAPanelIsDrawnAroundIt_ThenItsSemanticsAreTheResultsAlone',
    (tester) async {
      // Disposed in `finally`, not by addTearDown: flutter_test checks for a
      // live handle when the body ends, before the tear-downs.
      final semantics = tester.ensureSemantics();
      try {
        await pump(tester, ChimeraTheme.light(), result());
        final alone = semanticsSummary(tester, find.byKey(host));
        await pump(tester, ChimeraTheme.light(), ResultPanel(child: result()));

        expect(semanticsSummary(tester, find.byKey(host)), alone);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'GivenAMaximumHeight_WhenTheChildScrollsInside_ThenThePanelIsConstrainedAndAddsNoScrollView',
    (tester) async {
      await pump(
        tester,
        ChimeraTheme.light(),
        ResultPanel(
          maxHeight: 240,
          child: const SingleChildScrollView(child: SizedBox(height: 1000)),
        ),
      );

      expect(tester.getSize(find.byType(ResultPanel)).height, 240);
      expect(find.byType(Scrollable), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'GivenNoMaximumHeight_WhenAShortChildIsDrawn_ThenThePanelFitsIt',
    (tester) async {
      await pump(
        tester,
        ChimeraTheme.light(),
        const ResultPanel(child: SizedBox(height: 40)),
      );

      expect(
        tester.getSize(find.byType(ResultPanel)).height,
        40 + 2 * (BifrostSpace.s16 + 1),
      );
    },
  );
}
