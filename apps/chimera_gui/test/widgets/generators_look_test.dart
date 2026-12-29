import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/look.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// One generator page, as its look test needs it.
final class _Generator {
  const _Generator({
    required this.route,
    required this.prefix,
    required this.count,
    required this.inputs,
    required this.mono,
    this.synthetic = false,
  });

  /// The page's address.
  final String route;

  /// The prefix of the page's Keys.
  final String prefix;

  /// The field whose value `0` the page refuses.
  final String count;

  /// The page's own inputs, the first one first.
  final List<String> inputs;

  /// Whether the result is data (mono) or prose (the text face).
  final bool mono;

  /// Whether the result carries the synthetic-data label under its heading.
  final bool synthetic;
}

/// The five generators drawn from the shared pieces (plan Task 8): what
/// their behaviour tests (`card_test.dart`, `identity_document_test.dart`,
/// `lorem_test.dart`, `password_test.dart`, `person_test.dart`) do not pin.
///
/// Card numbers, document numbers and passwords are data a user copies into
/// another tool: mono. Lorem is prose, and a synthetic person is a labelled
/// record (`Name: …`, `Address: …`, one text with its labels), which the
/// plan's Decision 6 names as prose: the text face.
void main() {
  const generators = <String, _Generator>{
    'card': _Generator(
      route: '/card/generate',
      prefix: 'card',
      count: 'count',
      inputs: ['network', 'count'],
      mono: true,
      synthetic: true,
    ),
    'identity document': _Generator(
      route: '/document/generate',
      prefix: 'identity-document',
      count: 'count',
      inputs: ['locale', 'type', 'count'],
      mono: true,
      synthetic: true,
    ),
    'lorem': _Generator(
      route: '/lorem/generate',
      prefix: 'lorem',
      count: 'count',
      inputs: ['unit', 'count'],
      mono: false,
    ),
    'password': _Generator(
      route: '/password/generate',
      prefix: 'password',
      count: 'length',
      inputs: ['length'],
      mono: true,
    ),
    'person': _Generator(
      route: '/person/generate',
      prefix: 'person',
      count: 'count',
      inputs: ['locale', 'min-age', 'max-age', 'count'],
      mono: false,
      synthetic: true,
    ),
  };

  for (final MapEntry(key: name, value: page) in generators.entries) {
    Finder control(String part) => find.byKey(Key('${page.prefix}-$part'));

    Future<void> pumpPage(
      WidgetTester tester, {
      Size size = const Size(768, 1024),
      double textScale = 1,
      Brightness brightness = Brightness.light,
    }) => pumpLook(
      tester,
      ChimeraApp(initialLocation: page.route),
      size: size,
      textScale: textScale,
      brightness: brightness,
    );

    Future<void> showResult(WidgetTester tester) =>
        tapInView(tester, control('generate'));

    Future<void> showFailure(WidgetTester tester) async {
      await tester.ensureVisible(control(page.count));
      await tester.enterText(control(page.count), '0');
      await tapInView(tester, control('generate'));
    }

    group(name, () {
      for (final brightness in Brightness.values) {
        testWidgets(
          'Given${brightness.name}Theme_WhenThePageIsOpen_ThenItIsAToolPageWhoseGenerateIsThePrimaryAction',
          (tester) async {
            await pumpPage(tester, brightness: brightness);

            expectToolPage(
              tester,
              submit: control('generate'),
              first: control(page.inputs.first),
            );
          },
        );
      }

      testWidgets(
        'GivenAResult_WhenItIsShown_ThenItSitsInAResultPanelUnderItsHeading',
        (tester) async {
          await pumpPage(tester);
          await showResult(tester);

          expectInPanel(
            tester,
            region: control('result'),
            output: control('output'),
            mono: page.mono,
          );
          expectHeadingGap(
            tester,
            control(page.synthetic ? 'synthetic-label' : 'output'),
          );
        },
      );

      if (page.synthetic) {
        for (final brightness in Brightness.values) {
          testWidgets(
            'Given${brightness.name}ThemeAndAResult_WhenItIsShown_ThenItsSyntheticNoticeIsAWarningLineAboveTheRecords',
            (tester) async {
              await pumpPage(tester, brightness: brightness);
              await showResult(tester);
              final notice = control('synthetic-label');
              final line = find.ancestor(
                of: notice,
                matching: find.byType(WarningLine),
              );

              expectWarningLine(tester, notice);
              expect(
                find.descendant(
                  of: line,
                  matching: find.byIcon(Icons.warning_amber_outlined),
                ),
                findsOneWidget,
              );
              expect(
                tester.getTopLeft(control('output')).dy -
                    tester.getBottomLeft(line).dy,
                BifrostSpace.s8,
              );
            },
          );
        }
      }

      testWidgets(
        'GivenAResult_WhenItIsShown_ThenItsCopyAndSaveStandApartUnderThePanel',
        (tester) async {
          await pumpPage(tester);
          await showResult(tester);
          final panel = find.descendant(
            of: control('result'),
            matching: find.byType(ResultPanel),
          );

          expect(
            tester.getTopLeft(control('copy')).dy -
                tester.getBottomLeft(panel).dy,
            BifrostSpace.s8,
          );
          expect(
            tester.getTopLeft(control('save')).dy -
                tester.getBottomLeft(control('copy')).dy,
            BifrostSpace.s8,
          );
        },
      );

      testWidgets(
        'GivenAFailure_WhenItIsShown_ThenItIsAFailureLineUnderTheGenerateButton',
        (tester) async {
          await pumpPage(tester);
          await showFailure(tester);

          expectFailureLine(tester, control('error'));
          expect(
            tester.getTopLeft(find.byType(FailureLine)).dy -
                tester.getBottomLeft(control('generate')).dy,
            BifrostSpace.s8,
          );
        },
      );

      testWidgets('GivenTheInputs_WhenDrawn_ThenTheThemeDrawsTheirOutline', (
        tester,
      ) async {
        await pumpPage(tester);

        expectThemeBorders(tester, {
          for (final input in page.inputs) input: control(input),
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
        'GivenATallWindow_WhenAResultIsShown_ThenEveryControlIsWholeAndTheTapTargetGuidelinesPass',
        (tester) async {
          final handle = tester.ensureSemantics();
          try {
            await pumpPage(tester, size: const Size(800, 1200));
            await showResult(tester);

            expectWholeInView(tester, {
              for (final part in [
                ...page.inputs,
                'generate',
                'result',
                'copy',
                'save',
              ])
                part: control(part),
            });
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
          } finally {
            handle.dispose();
          }
        },
      );
    });
  }

  testWidgets(
    'GivenThePasswordPage_WhenDrawn_ThenItsClassSwitchesAreTheThemesTouchTargets',
    (tester) async {
      await pumpLook(
        tester,
        const ChimeraApp(initialLocation: '/password/generate'),
        size: const Size(320, 568),
        textScale: 2,
      );

      for (final name in ['lowercase', 'uppercase', 'digits', 'symbols']) {
        final control = find.byKey(Key('password-$name'));
        await tester.ensureVisible(control);
        expectTouchSize(tester, control, reason: name);
      }
      expect(tester.takeException(), isNull);
    },
  );
}
