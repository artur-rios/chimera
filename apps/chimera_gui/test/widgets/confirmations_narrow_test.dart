import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:bifrost_ui/testing.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/confirmation_pages.dart';
import '../support/confirmation_pins.dart';
import '../support/page_look.dart';

/// The two confirmations in the narrowest window with the largest text
/// (320 x 568 at text x 2; rulings C33 and C36), drawn in the application's
/// fonts: where a heading at twice its size wraps decides how much of the
/// body the window shows, and the test engine's square glyphs, wider than
/// any letter, wrap it after every word. Fonts loaded stay loaded for the
/// rest of the file, so these tests have a file of their own and the pins
/// at the two other windows keep the engine's font, as before the move.
void main() {
  const size = Size(320, 568);
  final window = Offset.zero & size;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadBifrostFonts();
  });

  void pinNarrow({
    required String name,
    required Future<void> Function(WidgetTester tester) pump,
    required Key opener,
    required Finder body,
    required Key cancel,
    required Key confirm,
    required void Function() nothingDone,
  }) {
    /// The body's own copy: the last match, the route being built after
    /// the page, which may show the same words.
    Finder dialogBody() => body.last;

    /// The part of the window the body's scroll view shows.
    Rect shown(WidgetTester tester) {
      final scrollable = find.ancestor(
        of: dialogBody(),
        matching: find.byType(Scrollable),
      );
      expect(scrollable, findsWidgets, reason: 'the body is in a scroll view');
      return tester.getRect(scrollable.first).intersect(window);
    }

    double firstLine(WidgetTester tester) {
      final editable = find.descendant(
        of: dialogBody(),
        matching: find.byType(EditableText),
        matchRoot: true,
      );
      if (editable.evaluate().isNotEmpty) {
        return tester
            .state<EditableTextState>(editable)
            .renderEditable
            .preferredLineHeight;
      }
      return tester
          .renderObject<RenderParagraph>(
            find
                .descendant(
                  of: dialogBody(),
                  matching: find.byType(RichText),
                  matchRoot: true,
                )
                .first,
          )
          .getFullHeightForCaret(const TextPosition(offset: 0));
    }

    group('$name confirmation, 320 x 568 at text x 2', () {
      testWidgets(
        'GivenTheNarrowestWindowAndLargestText_WhenTheConfirmationOpens_ThenItsBodyStartsInViewAndScrollsToItsEndBetweenWholeActions',
        (tester) async {
          await pump(tester);
          await tapInView(tester, find.byKey(opener));
          expect(tester.takeException(), isNull);
          final line = firstLine(tester);
          final text = tester.getRect(dialogBody());
          final view = shown(tester);

          expect(view.height, greaterThanOrEqualTo(line), reason: '$view');
          expect(text.top, greaterThanOrEqualTo(view.top - 0.5));
          expect(
            text.top + line,
            lessThanOrEqualTo(view.bottom + 0.5),
            reason: 'the first line ($text, $line high) shows in $view',
          );
          expect(
            text.bottom,
            greaterThan(view.bottom),
            reason: 'the body is longer than its view, and scrolls',
          );
          for (final action in [cancel, confirm]) {
            final rect = tester.getRect(find.byKey(action));
            expect(window.intersect(rect), rect, reason: '$action in view');
            expect(
              rect.height,
              greaterThanOrEqualTo(BifrostSizes.minTarget),
              reason: '$action',
            );
          }

          for (
            var drag = 0;
            drag < 40 &&
                tester.getRect(dialogBody()).bottom > view.bottom + 0.5;
            drag++
          ) {
            await tester.dragFrom(view.center, const Offset(0, -120));
            await tester.pumpAndSettle();
          }

          expect(
            tester.getRect(dialogBody()).bottom,
            lessThanOrEqualTo(view.bottom + 0.5),
            reason: 'the last line comes into view',
          );
          expect(find.byKey(confirm), findsOneWidget, reason: 'still open');
          for (final action in [cancel, confirm]) {
            final rect = tester.getRect(find.byKey(action));
            expect(window.intersect(rect), rect, reason: '$action in view');
          }
          expect(tester.takeException(), isNull);
        },
      );

      // Ruling C36: here the confirmation is Bifrost's bottom sheet, which
      // takes the whole window when its content is taller than the window,
      // so no barrier shows to tap (at 1024 and 360 px it does, and the
      // pins tap it). A body the user can read beats a strip of barrier
      // beside a dialog whose words are hidden; the ways out are Cancel,
      // Escape and a drag down on the sheet.
      testWidgets(
        'GivenTheNarrowestWindowAndLargestText_WhenTheConfirmationOpens_ThenItsSheetFillsTheWindowWithNoBarrierShowing',
        (tester) async {
          await pump(tester);
          await tapInView(tester, find.byKey(opener));

          // The confirmation's own surface: the outermost Material above
          // its button.
          final surface = tester.getRect(
            find
                .ancestor(
                  of: find.byKey(confirm),
                  matching: find.byType(Material),
                )
                .last,
          );
          expect(find.byType(BottomSheet), findsOneWidget);
          expect(surface, window, reason: 'no barrier is left to tap');
        },
      );

      for (final way in ['Cancel', 'Escape', 'DragDown']) {
        testWidgets(
          'GivenTheNarrowestWindowAndLargestText_WhenTheConfirmationIsLeftBy${way}_ThenNothingIsDoneAndFocusReturnsToTheOpener',
          (tester) async {
            await pump(tester);
            await focusOpener(tester, opener);
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            await tester.pumpAndSettle();
            expect(find.byKey(confirm), findsOneWidget);

            switch (way) {
              case 'Cancel':
                await tester.tap(find.byKey(cancel));
              case 'Escape':
                await tester.sendKeyEvent(LogicalKeyboardKey.escape);
              default:
                // From the sheet's top edge, its drag handle's row, down
                // past the window's foot.
                await tester.dragFrom(
                  Offset(size.width / 2, 12),
                  Offset(0, size.height),
                );
            }
            await tester.pumpAndSettle();

            expect(find.byKey(confirm), findsNothing);
            expect(focusedButton(), opener);
            nothingDone();
          },
        );
      }
    });
  }

  final clean = CleanConfirmationPage();
  // Twelve projects: a preview longer than the narrowest window.
  pinNarrow(
    name: 'dotnet clean',
    pump: (tester) => clean.pump(tester, size, textScale: 2, projects: 12),
    opener: const Key('dotnet-clean-delete'),
    body: find.textContaining('Selected scope: /selected/src'),
    cancel: const Key('dotnet-clean-cancel'),
    confirm: const Key('dotnet-clean-confirm'),
    nothingDone: () => expect(clean.deleted, isEmpty),
  );

  final update = UpdateConfirmationPage();
  pinNarrow(
    name: 'update apply',
    pump: (tester) => update.pump(tester, size, textScale: 2),
    opener: const Key('update-apply-action'),
    body: find.textContaining('verify SHA-256'),
    cancel: const Key('update-apply-cancel'),
    confirm: const Key('update-apply-confirm'),
    nothingDone: () => expect(update.applied, 0),
  );
}
