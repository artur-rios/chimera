import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'page_look.dart';

/// The button the primary focus is in, by its Key, or null.
Key? focusedButton() {
  Key? key;
  FocusManager.instance.primaryFocus?.context?.visitAncestorElements((element) {
    if (element.widget case ButtonStyleButton(key: final found)) {
      key = found;
      return false;
    }
    return true;
  });
  return key;
}

/// Brings the keyboard focus to [opener] with Tab, as a keyboard user
/// reaches it, so that a confirmation it opens hands the focus back to it.
Future<void> focusOpener(WidgetTester tester, Key opener) async {
  await tester.ensureVisible(find.byKey(opener));
  await tester.pumpAndSettle();
  for (var tab = 0; tab < 40 && focusedButton() != opener; tab++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
  }
  expect(focusedButton(), opener, reason: 'Tab reaches the opener');
}

/// What a confirmation dialog of Chimera's does, pinned as it was before the
/// redesign (plan Task 8, Step 1), so that a change of how it is shown keeps
/// it: at a wide window and at a phone's.
///
/// The page is pumped by [pump] (in a window of the size given) and brought
/// to where its [opener] button opens the confirmation; the confirmation
/// has a `TextButton` [cancel] then a `FilledButton` [confirm], with the
/// words [cancelText] and [confirmText], and shows each of [texts] (with
/// the number of times each is on screen while it is open, the page's own
/// included). [nothingDone] says that the confirmed operation has not run.
void pinConfirmation({
  required String name,
  required Future<void> Function(WidgetTester tester, Size size) pump,
  required Key opener,
  required Key cancel,
  required Key confirm,
  required String cancelText,
  required String confirmText,
  required Map<String, int> texts,
  required void Function() nothingDone,
}) {
  const sizes = <String, Size>{
    'Wide': Size(1024, 768),
    'Phone': Size(360, 760),
  };

  Future<void> open(WidgetTester tester) async {
    await tapInView(tester, find.byKey(opener));
  }

  /// The labels of the nodes that scope and name a route, from [target]'s
  /// node up to the root.
  List<String> namedRoutes(WidgetTester tester, Finder target) {
    final labels = <String>[];
    for (
      SemanticsNode? node = tester.getSemantics(target);
      node != null;
      node = node.parent
    ) {
      final data = node.getSemanticsData();
      if (data.flagsCollection.namesRoute && data.flagsCollection.scopesRoute) {
        labels.add(data.label);
      }
    }
    return labels;
  }

  for (final MapEntry(key: window, value: size) in sizes.entries) {
    group('$name confirmation, $window', () {
      testWidgets(
        'GivenThe${window}Window_WhenTheConfirmationOpens_ThenItShowsItsWordsAndCancelThenConfirm',
        (tester) async {
          await pump(tester, size);
          await open(tester);

          expect(tester.widget<TextButton>(find.byKey(cancel)), isNotNull);
          expect(tester.widget<FilledButton>(find.byKey(confirm)), isNotNull);
          expect(
            find.descendant(
              of: find.byKey(cancel),
              matching: find.text(cancelText),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: find.byKey(confirm),
              matching: find.text(confirmText),
            ),
            findsOneWidget,
          );
          for (final MapEntry(key: text, value: times) in texts.entries) {
            expect(
              find.textContaining(text),
              findsNWidgets(times),
              reason: text,
            );
          }
          final c = tester.getRect(find.byKey(cancel));
          final k = tester.getRect(find.byKey(confirm));
          expect(
            k.left >= c.right || k.top >= c.bottom,
            isTrue,
            reason: 'the confirming button comes last: cancel $c, confirm $k',
          );
        },
      );

      testWidgets(
        'GivenThe${window}Window_WhenTheConfirmationOpens_ThenFocusIsInItOnNoButtonAndTabVisitsCancelThenConfirm',
        (tester) async {
          await pump(tester, size);
          await open(tester);

          final scope = FocusManager.instance.primaryFocus;
          expect(scope, isA<FocusScopeNode>());
          expect(focusedButton(), isNull);
          expect(
            Focus.of(
              tester.element(
                find
                    .descendant(
                      of: find.byKey(confirm),
                      matching: find.byType(Text),
                    )
                    .first,
              ),
            ).ancestors,
            contains(scope),
            reason: 'the focused scope is the confirmation\'s',
          );
          for (final expected in [cancel, confirm, cancel]) {
            await tester.sendKeyEvent(LogicalKeyboardKey.tab);
            await tester.pump();
            expect(focusedButton(), expected);
          }
        },
      );

      testWidgets(
        'GivenThe${window}Window_WhenTheConfirmationIsLeftByEscape_ThenNothingIsDoneAndFocusReturnsToTheOpener',
        (tester) async {
          await pump(tester, size);
          await focusOpener(tester, opener);
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(find.byKey(confirm), findsOneWidget);

          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();

          expect(find.byKey(confirm), findsNothing);
          expect(find.byKey(opener), findsOneWidget);
          expect(focusedButton(), opener);
          nothingDone();
        },
      );

      testWidgets(
        'GivenThe${window}Window_WhenTheBarrierIsTapped_ThenTheConfirmationClosesAndNothingIsDone',
        (tester) async {
          await pump(tester, size);
          await open(tester);

          await tester.tapAt(const Offset(4, 4));
          await tester.pumpAndSettle();

          expect(find.byKey(confirm), findsNothing);
          expect(find.byKey(opener), findsOneWidget);
          nothingDone();
        },
      );

      testWidgets(
        'GivenThe${window}Window_WhenCancelIsChosen_ThenNothingIsDoneAndFocusReturnsToTheOpener',
        (tester) async {
          await pump(tester, size);
          await focusOpener(tester, opener);
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();

          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          expect(focusedButton(), cancel);
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();

          expect(find.byKey(confirm), findsNothing);
          expect(focusedButton(), opener);
          nothingDone();
        },
      );

      testWidgets(
        'GivenThe${window}Window_WhenTheConfirmationOpens_ThenAScreenReaderIsToldOfOneAlert',
        (tester) async {
          final handle = tester.ensureSemantics();
          try {
            await pump(tester, size);
            await open(tester);

            final labels = MaterialLocalizations.of(
              tester.element(find.byKey(confirm)),
            );
            // Ruling C33: below 600 px the confirmation is Bifrost's bottom
            // sheet, whose route Material names "Dialog" (its label for a
            // modal sheet, as every app on Bifrost gives) where the centred
            // dialog says "Alert". The one pin the move changes.
            expect(namedRoutes(tester, find.byKey(confirm)), [
              if (window == 'Phone')
                labels.dialogLabel
              else
                labels.alertDialogLabel,
            ]);
          } finally {
            handle.dispose();
          }
        },
      );
    });
  }
}
