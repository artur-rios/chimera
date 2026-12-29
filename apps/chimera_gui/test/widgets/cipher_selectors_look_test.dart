import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:bifrost_ui/testing.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/look.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The two cipher pages' selectors (the cipher and what to do with the
/// symbols it does not know) as the pages draw them, in both languages, from
/// the medium window class up and at three text sizes: `look_test.dart`
/// checks [FieldPair] with stand-in fields, this file with the real
/// dropdowns.
///
/// Measured in the fonts the app draws them with: the test engine's box
/// font is wider than Geist.
void main() {
  setUpAll(loadBifrostFonts);

  const longestCipher = {'en': 'Rail Fence', 'pt-BR': 'Cerca de trilhos'};
  const policies = {
    'en': ['Preserve unsupported symbols', 'Reject unsupported symbols'],
    'pt-BR': [
      'Preservar s\u00EDmbolos n\u00E3o compat\u00EDveis',
      'Rejeitar s\u00EDmbolos n\u00E3o compat\u00EDveis',
    ],
  };

  /// The values wider than the whole column even when the selectors stack,
  /// which therefore end in an ellipsis (`oneLineSelection`): every other
  /// value is drawn whole.
  final widerThanTheColumn = {
    ('pt-BR', 600.0, 2.0): {
      'Preservar s\u00EDmbolos n\u00E3o compat\u00EDveis',
      'Rejeitar s\u00EDmbolos n\u00E3o compat\u00EDveis',
    },
  };

  for (final page in ['decode', 'encode']) {
    final prefix = 'cipher-$page';
    final name = 'Cipher${page[0].toUpperCase()}${page.substring(1)}';
    Finder control(String name) => find.byKey(Key('$prefix-$name'));

    Future<void> select(WidgetTester tester, String name, String label) async {
      await tapInView(tester, control(name));
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    Future<void> pumpPage(
      WidgetTester tester,
      String locale,
      double width,
      double textScale,
    ) => pumpLook(
      tester,
      ChimeraApp(localeTag: locale, initialLocation: '/cipher/$page'),
      size: Size(width, 1024),
      textScale: textScale,
    );

    /// Whether the chosen [value] of the selector [name] is cut.
    bool isCut(WidgetTester tester, String name, String value) => tester
        .renderObject<RenderParagraph>(
          find.descendant(
            of: find.descendant(of: control(name), matching: find.text(value)),
            matching: find.byType(RichText),
          ),
        )
        .didExceedMaxLines;

    for (final locale in ['en', 'pt-BR']) {
      for (final width in [600.0, 768.0, 1028.0]) {
        for (final textScale in [1.0, 1.5, 2.0]) {
          // Half of a 552 px column (a 600 px window) is too narrow for the
          // policies, and half of a 720 px one holds them at 1x only.
          final row = width > 600 && textScale == 1;
          final cut = widerThanTheColumn[(locale, width, textScale)] ?? {};

          testWidgets(
            'Given${name}In${locale}At${width.toInt()}PxAndText${textScale}x_WhenEachLongValueIsChosen_ThenTheSelectors${row ? 'ShareARow' : 'Stack'}And${cut.isEmpty ? 'NoValueIsCut' : 'OnlyAValueWiderThanTheColumnIsCut'}',
            (tester) async {
              await pumpPage(tester, locale, width, textScale);
              await select(tester, 'cipher', longestCipher[locale]!);

              for (final policy in policies[locale]!) {
                await select(tester, 'policy', policy);

                final pair = tester.getRect(find.byType(FieldPair));
                final first = tester.getRect(control('cipher'));
                final second = tester.getRect(control('policy'));
                final half = (pair.width - BifrostSpace.s8) / 2;
                final widest = [
                  for (final name in ['cipher', 'policy'])
                    tester
                        .renderObject<RenderBox>(control(name))
                        .getMaxIntrinsicWidth(double.infinity),
                ];
                final where =
                    '$policy: natural widths $widest, half $half, '
                    'cipher $first, policy $second';

                expect(
                  widest.every((width) => width <= half),
                  row,
                  reason: 'they share a row when both fit half: $where',
                );
                if (row) {
                  expect(second.top, first.top, reason: where);
                  expect(first.left, pair.left, reason: where);
                  expect(
                    second.left - first.right,
                    BifrostSpace.s8,
                    reason: where,
                  );
                  expect(first.width, half, reason: where);
                  expect(second.width, half, reason: where);
                } else {
                  expect(second.left, first.left, reason: where);
                  expect(
                    second.top - first.bottom,
                    BifrostSpace.s8,
                    reason: where,
                  );
                  expect(first.width, pair.width, reason: where);
                  expect(second.width, pair.width, reason: where);
                }
                expect(
                  isCut(tester, 'cipher', longestCipher[locale]!),
                  isFalse,
                  reason: where,
                );
                expect(
                  isCut(tester, 'policy', policy),
                  cut.contains(policy),
                  reason: where,
                );
                if (cut.isNotEmpty) {
                  expect(widest.last, greaterThan(pair.width), reason: where);
                }
                expect(tester.takeException(), isNull, reason: where);
              }
            },
          );
        }
      }

      testWidgets(
        'Given${name}In${locale}At360Px_WhenAResultIsShown_ThenTheSelectorsStackAndSoDoCopyAndSaveAtTheirOwnWidth',
        (tester) async {
          await pumpPage(tester, locale, 360, 1);
          await tester.enterText(control('input'), 'abc');
          await tester.enterText(control('shift'), '3');
          await tapInView(tester, control('submit'));

          final column = tester.getRect(find.byType(FieldPair));
          final cipher = tester.getRect(control('cipher'));
          final policy = tester.getRect(control('policy'));
          final copy = tester.getRect(control('copy'));
          final save = tester.getRect(control('save'));
          expect(policy.top, greaterThan(cipher.bottom));
          expect(save.top, greaterThan(copy.bottom));
          expect(save.left, copy.left);
          expect(copy.width, lessThan(column.width));
          expect(save.width, lessThan(column.width));
        },
      );
    }
  }
}
