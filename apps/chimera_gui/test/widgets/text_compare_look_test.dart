import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The text comparison page drawn from the shared pieces (plan Task 7): what
/// its behaviour tests (`app_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('text-compare-$name'));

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
            initialLocation: '/text/compare',
            textCompareLeftFilePicker: () async =>
                throw StateError('unreadable'),
          )
        : const ChimeraApp(localeTag: 'en', initialLocation: '/text/compare'),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tester.enterText(control('left-input'), 'same line\nold line');
    await tester.enterText(control('right-input'), 'same line\nnew line');
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tapInView(tester, control('left-file'));
  }

  /// The index of the span whose kind reads [words].
  int spanOf(WidgetTester tester, String words) {
    final key =
        tester
                .widget<Text>(
                  find.byWidgetPredicate(
                    (widget) =>
                        widget is Text &&
                        widget.data == words &&
                        widget.key is ValueKey<String> &&
                        (widget.key! as ValueKey<String>).value.endsWith(
                          '-kind',
                        ),
                  ),
                )
                .key!
            as ValueKey<String>;
    return int.parse(RegExp(r'span-(\d+)-kind').firstMatch(key.value)![1]!);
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
      tester.getSize(control('granularity')).width,
      BifrostSizes.readingMax,
    );
  });

  // Two columns from 720 px of content (a 768 px window, less its two
  // 24 px insets), one below.
  for (final (width, columns) in [(767.0, 1), (768.0, 2), (1440.0, 2)]) {
    testWidgets(
      'GivenAWindowOf${width.toInt()}_WhenThePageIsOpen_ThenItsTextsSitIn${columns}Columns',
      (tester) async {
        await pumpPage(tester, size: Size(width, 1024));

        expect(
          tester.getRect(control('left-input')).top ==
              tester.getRect(control('right-input')).top,
          columns == 2,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'GivenDifferences_WhenShown_ThenTheySitInAResultPanelUnderItsHeadingWithTheLinesInTheMono',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);

      for (final words in ['Unchanged', 'Removed', 'Added']) {
        final index = spanOf(tester, words);
        expectInPanel(
          tester,
          region: control('result-semantics'),
          output: control('span-$index-text'),
        );
        expectMono(tester, control('span-$index-kind'), mono: false);
      }
      expectHeadingGap(tester, control('spans'));
    },
  );

  testWidgets(
    'GivenARemovedAndAnAddedSpan_WhenShown_ThenTheirIconWordsAndFillTellThemApart',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);
      final scheme = Theme.of(tester.element(control('result'))).colorScheme;

      for (final (words, icon, fill, on, struck) in [
        (
          'Removed',
          Icons.remove_circle_outline,
          scheme.errorContainer,
          scheme.onErrorContainer,
          true,
        ),
        (
          'Added',
          Icons.add_circle_outline,
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
          false,
        ),
      ]) {
        final span = control('span-${spanOf(tester, words)}');
        final decoration =
            tester.widget<Container>(span).decoration! as BoxDecoration;
        expect(decoration.color, fill, reason: words);
        expect(
          tester
              .widget<Icon>(
                find.descendant(of: span, matching: find.byType(Icon)),
              )
              .icon,
          icon,
          reason: words,
        );
        final text = tester.widget<SelectableText>(
          find.descendant(of: span, matching: find.byType(SelectableText)),
        );
        expect(text.style?.color, on, reason: words);
        expect(
          text.style?.decoration,
          struck ? TextDecoration.lineThrough : null,
          reason: words,
        );
      }
    },
  );

  testWidgets(
    'GivenASpan_WhenShown_ThenItsCornerPaddingAndGapAreBifrostTokens',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);

      final span = tester.widget<Container>(control('span-0'));
      expect(
        (span.decoration! as BoxDecoration).borderRadius,
        BorderRadius.circular(BifrostRadius.field),
      );
      expect(span.padding, const EdgeInsets.all(BifrostSpace.s12));
      expect(span.margin, const EdgeInsets.only(bottom: BifrostSpace.s8));
    },
  );

  for (final textScale in [1.0, 2.0]) {
    testWidgets(
      'GivenText${textScale}x_WhenASpanIsShown_ThenItsIconIsOneLineOfItsWordsHigh',
      (tester) async {
        await pumpPage(
          tester,
          size: textScale == 1 ? const Size(768, 1024) : const Size(320, 568),
          textScale: textScale,
        );
        await showResult(tester);
        final index = spanOf(tester, 'Removed');
        await tester.ensureVisible(control('span-$index'));
        await tester.pumpAndSettle();

        final kind = control('span-$index-kind');
        final icon = find.descendant(
          of: control('span-$index'),
          matching: find.byType(Icon),
        );
        final line = tester
            .widget<RichText>(
              find.descendant(of: kind, matching: find.byType(RichText)),
            )
            .text
            .style!;
        expect(
          tester.getSize(icon).height,
          moreOrLessEquals(
            textScale * line.fontSize! * line.height!,
            epsilon: 0.01,
          ),
        );
        // On the words' first line, however many lines they take.
        expect(tester.getTopLeft(icon).dy, tester.getTopLeft(kind).dy);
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

  testWidgets('GivenTheInputs_WhenDrawn_ThenTheThemeDrawsTheirOutline', (
    tester,
  ) async {
    await pumpPage(tester);

    expectThemeBorders(tester, {
      for (final name in ['left-input', 'right-input', 'granularity'])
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
          await expectReachable(tester, control('span-0'));
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }
}
