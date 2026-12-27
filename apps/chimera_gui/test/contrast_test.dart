import 'dart:math' as math;

import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/look.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/page_look.dart';

/// Every colour pair the shared pieces compose, measured as they are drawn
/// in both themes, against WCAG 2.2 AA: 4.5:1 for words, 3:1 for a glyph or
/// an edge that tells a region apart (1.4.11).
///
/// Each pair is read from the widget that draws it, not from the token it
/// should be: a piece that changes its colour changes what is measured.
void main() {
  const words = 4.5;
  const graphic = 3.0;

  /// The contrast ratio of two opaque colours (WCAG 2.2, relative
  /// luminance).
  double ratio(Color a, Color b) {
    expect(a.a, 1, reason: '$a is not opaque');
    expect(b.a, 1, reason: '$b is not opaque');
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  Widget sample() => Builder(
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FailureLine(child: Text('failure', key: Key('page-failure'))),
        const WarningLine(child: Text('warning', key: Key('page-warning'))),
        const MutedLine(child: Text('muted', key: Key('page-muted'))),
        ResultPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'heading',
                key: const Key('panel-heading'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SelectableText(
                'mono',
                key: const Key('panel-mono'),
                style: monoOf(context),
              ),
              const FailureLine(
                child: Text('failure', key: Key('panel-failure')),
              ),
              const WarningLine(
                child: Text('warning', key: Key('panel-warning')),
              ),
            ],
          ),
        ),
        ElevatedButton(
          key: const Key('primary'),
          style: primaryActionStyle(context),
          onPressed: () {},
          child: const Text('primary'),
        ),
      ],
    ),
  );

  for (final theme in [ChimeraTheme.light(), ChimeraTheme.dark()]) {
    final name = theme.brightness.name;

    testWidgets(
      'Given${name}Theme_WhenTheSharedPiecesAreDrawn_ThenEveryPairTheyComposeIsAA',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(body: sample()),
          ),
        );
        await tester.pumpAndSettle();

        final page = theme.scaffoldBackgroundColor;
        final panelDecoration =
            tester
                    .widget<Container>(
                      find.descendant(
                        of: find.byType(ResultPanel),
                        matching: find.byType(Container),
                      ),
                    )
                    .decoration!
                as BoxDecoration;
        final panel = panelDecoration.color!;
        final edge = (panelDecoration.border! as Border).top.color;

        Color text(String key) => tester
            .widget<RichText>(
              find
                  .descendant(
                    of: find.byKey(Key(key)),
                    matching: find.byType(RichText),
                  )
                  .first,
            )
            .text
            .style!
            .color!;
        Color editable(String key) => tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(EditableText),
              ),
            )
            .style
            .color!;
        Color glyph(String key, Type line) => tester
            .widget<Icon>(
              find.descendant(
                of: find.ancestor(
                  of: find.byKey(Key(key)),
                  matching: find.byType(line),
                ),
                matching: find.byType(Icon),
              ),
            )
            .color!;
        final primary = tester.widget<Material>(
          find
              .descendant(
                of: find.byKey(const Key('primary')),
                matching: find.byType(Material),
              )
              .first,
        );

        final pairs = <String, (Color, Color, double)>{
          'failure words on the page': (text('page-failure'), page, words),
          'failure words on a result panel': (
            text('panel-failure'),
            panel,
            words,
          ),
          'failure glyph on the page': (
            glyph('page-failure', FailureLine),
            page,
            graphic,
          ),
          'failure glyph on a result panel': (
            glyph('panel-failure', FailureLine),
            panel,
            graphic,
          ),
          'warning words on the page': (text('page-warning'), page, words),
          'muted words on the page': (text('page-muted'), page, words),
          'warning words on a result panel': (
            text('panel-warning'),
            panel,
            words,
          ),
          'warning glyph on the page': (
            glyph('page-warning', WarningLine),
            page,
            graphic,
          ),
          'warning glyph on a result panel': (
            glyph('panel-warning', WarningLine),
            panel,
            graphic,
          ),
          'result panel edge on the page': (edge, page, graphic),
          'result panel heading on its fill': (
            text('panel-heading'),
            panel,
            words,
          ),
          'mono result on a result panel': (
            editable('panel-mono'),
            panel,
            words,
          ),
          'primary label on its fill': (text('primary'), primary.color!, words),
        };

        final failing = <String>[
          for (final MapEntry(key: what, value: (fg, bg, minimum))
              in pairs.entries)
            if (ratio(fg, bg) < minimum)
              '$what: ${ratio(fg, bg).toStringAsFixed(2)} < $minimum',
        ];
        expect(failing, isEmpty);
      },
    );
  }

  // The pairs the pages compose of their own, read from the pages as they
  // are drawn, in both themes (the theme follows the system).
  for (final brightness in Brightness.values) {
    final name = brightness.name;

    testWidgets(
      'Given${name}Theme_WhenTextCompareShowsEachKindOfSpan_ThenItsWordsAndIconAreAAOnItsFill',
      (tester) async {
        await pumpLook(
          tester,
          const ChimeraApp(localeTag: 'en', initialLocation: '/text/compare'),
          brightness: brightness,
        );
        await tester.enterText(
          find.byKey(const Key('text-compare-left-input')),
          'same line\nold line',
        );
        await tester.enterText(
          find.byKey(const Key('text-compare-right-input')),
          'same line\nnew line',
        );
        await tapInView(tester, find.byKey(const Key('text-compare-submit')));

        final pairs = <String, (Color, Color, double)>{};
        for (var index = 0; index < 3; index++) {
          final span = find.byKey(Key('text-compare-span-$index'));
          final fill =
              (tester.widget<Container>(span).decoration! as BoxDecoration)
                  .color!;
          final kind = tester
              .widget<Text>(find.byKey(Key('text-compare-span-$index-kind')))
              .data!;
          final label = tester
              .widget<RichText>(
                find.descendant(
                  of: find.byKey(Key('text-compare-span-$index-kind')),
                  matching: find.byType(RichText),
                ),
              )
              .text
              .style!
              .color!;
          final text = tester
              .widget<EditableText>(
                find.descendant(
                  of: find.byKey(Key('text-compare-span-$index-text')),
                  matching: find.byType(EditableText),
                ),
              )
              .style
              .color!;
          final icon = tester
              .widget<Icon>(
                find.descendant(of: span, matching: find.byType(Icon)),
              )
              .color!;
          pairs['$kind span: its kind on its fill'] = (label, fill, words);
          pairs['$kind span: its text on its fill'] = (text, fill, words);
          pairs['$kind span: its icon on its fill'] = (icon, fill, graphic);
        }
        expect(pairs, hasLength(9), reason: 'three kinds of span');

        final failing = <String>[
          for (final MapEntry(key: what, value: (fg, bg, minimum))
              in pairs.entries)
            if (ratio(fg, bg) < minimum)
              '$what: ${ratio(fg, bg).toStringAsFixed(2)} < $minimum',
        ];
        expect(failing, isEmpty);
      },
    );

    testWidgets(
      'Given${name}Theme_WhenTheJsonTableIsShown_ThenItsHeadersAndCellsAreAAOnTheirPanel',
      (tester) async {
        await pumpLook(
          tester,
          const ChimeraApp(
            localeTag: 'en',
            initialLocation: '/json/array-to-table',
          ),
          brightness: brightness,
        );
        await tester.enterText(
          find.byKey(const Key('json-table-input')),
          '[{"name":"Ada"}]',
        );
        await tapInView(tester, find.byKey(const Key('json-table-submit')));

        final panel =
            (tester
                        .widget<Container>(
                          find
                              .descendant(
                                of: find.byType(ResultPanel),
                                matching: find.byType(Container),
                              )
                              .first,
                        )
                        .decoration!
                    as BoxDecoration)
                .color!;
        Color drawn(String text) => tester
            .widget<RichText>(
              find.descendant(
                of: find.text(text),
                matching: find.byType(RichText),
              ),
            )
            .text
            .style!
            .color!;

        final pairs = <String, (Color, Color, double)>{
          'table heading on its panel': (drawn('name'), panel, words),
          'table cell on its panel': (drawn('Ada'), panel, words),
        };
        final failing = <String>[
          for (final MapEntry(key: what, value: (fg, bg, minimum))
              in pairs.entries)
            if (ratio(fg, bg) < minimum)
              '$what: ${ratio(fg, bg).toStringAsFixed(2)} < $minimum',
        ];
        expect(failing, isEmpty);
      },
    );
  }
}
