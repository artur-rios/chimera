import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/update_page.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The update page drawn from the shared pieces (plan Task 8): what its
/// behaviour tests (`update_check_test.dart`, `update_apply_confirm_test.dart`)
/// do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('update-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) => pumpLook(
    tester,
    MaterialApp(
      theme: ChimeraTheme.light(),
      darkTheme: ChimeraTheme.dark(),
      home: UpdatePage(
        catalog: const MessageCatalog(),
        localeTag: 'en',
        checker: () async => ChimeraSuccess<UpdateCheckResult>(
          UpdateCheckResult.available(
            SemanticVersion.parse('1.2.3'),
            ReleaseMetadata(
              releaseVersion: SemanticVersion.parse('2.0.0'),
              platform: ReleasePlatform.linux,
              application: ReleaseApplication.desktop,
              packageType: ReleasePackageType.portable,
              downloadUrl: Uri.parse(
                'https://github.com/artur-rios/chimera/releases/download/'
                'v2.0.0/chimera-desktop-linux-x64.tar.gz',
              ),
              checksum: 'a' * 64,
            ),
          ),
        ),
        applier: (release) async => ChimeraSuccess<UpdateApplyResult>(
          UpdateApplyResult(release: release, restartRequired: true),
        ),
      ),
    ),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> check(WidgetTester tester) =>
      tapInView(tester, control('check-action'));

  /// The button the primary focus is in, by its Key, or null.
  Key? focusedButton() {
    Key? key;
    FocusManager.instance.primaryFocus?.context?.visitAncestorElements((
      element,
    ) {
      if (element.widget case ButtonStyleButton(key: final found)) {
        key = found;
        return false;
      }
      return true;
    });
    return key;
  }

  Color? fill(WidgetTester tester, Finder button) => tester
      .widget<Material>(
        find.descendant(of: button, matching: find.byType(Material)).first,
      )
      .color;

  for (final brightness in Brightness.values) {
    testWidgets(
      'Given${brightness.name}Theme_WhenThePageIsOpen_ThenItIsAToolPageWhoseCheckIsThePrimaryAction',
      (tester) async {
        await pumpPage(tester, brightness: brightness);

        expectToolPage(
          tester,
          submit: control('check-action'),
          first: find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.text('Check for updates'),
          ),
        );
      },
    );

    // Ruling C35, one primary per view: once a release is found, install
    // (a FilledButton since its first release) is the primary action and
    // check steps back to the theme's tonal ElevatedButton.
    testWidgets(
      'Given${brightness.name}Theme_WhenAnUpdateIsFound_ThenInstallIsThePrimaryAndCheckTheTonalOne',
      (tester) async {
        await pumpPage(tester, brightness: brightness);
        final theme = Theme.of(tester.element(control('check-action')));
        expect(
          fill(tester, control('check-action')),
          theme.colorScheme.primary,
          reason: 'alone, check is the primary',
        );

        await check(tester);

        expect(
          fill(tester, control('apply-action')),
          theme.colorScheme.primary,
        );
        expect(
          fill(tester, control('check-action')),
          theme.elevatedButtonTheme.style!.backgroundColor!.resolve({}),
          reason: "the theme's own ElevatedButton, Bifrost's tonal one",
        );
        expect(
          fill(tester, control('check-action')),
          isNot(theme.colorScheme.primary),
        );
      },
    );
  }

  // The page takes the keyboard focus when it opens (a Focus around its
  // scroll view, since its first release): on the desktop an arrow key then
  // moves into the page at once, where with the route's own scope focused
  // nothing would move before a Tab. Pinned before the page was moved.
  testWidgets(
    'GivenTheDesktop_WhenThePageOpens_ThenItHoldsTheKeyboardFocusAndArrowDownReachesTheCheckButton',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        await pumpPage(tester, size: const Size(320, 400), textScale: 2);
        final opened = FocusManager.instance.primaryFocus;

        expect(opened, isNotNull);
        expect(opened, isNot(isA<FocusScopeNode>()));
        expect(focusedButton(), isNull);
        expect(
          find.descendant(
            of: find.byWidgetPredicate(
              (widget) => widget is Focus && widget.autofocus,
            ),
            matching: find.byType(Scrollable),
          ),
          findsWidgets,
          reason: 'the focused node holds the page',
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        expect(focusedButton(), const Key('update-check-action'));
        expect(
          tester.getRect(control('check-action')).bottom,
          lessThanOrEqualTo(400),
          reason: 'brought into view',
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets(
    'GivenAnUpdate_WhenFound_ThenItsInstallButtonStandsApartUnderTheCheckButton',
    (tester) async {
      await pumpPage(tester);
      await check(tester);

      expect(
        tester.getTopLeft(control('apply-action')).dy -
            tester.getBottomLeft(control('check-action')).dy,
        BifrostSpace.s12,
      );
    },
  );

  testWidgets(
    'GivenAWideWindow_WhenAnUpdateIsFound_ThenTheContentKeepsItsCap',
    (tester) async {
      await pumpPage(tester, size: const Size(1440, 900));
      await check(tester);

      expect(tester.getSize(control('check-action')).width, 720);
    },
  );

  testWidgets(
    'GivenNarrowLargeText_WhenAnUpdateIsFound_ThenNothingOverflowsAndItIsReachable',
    (tester) async {
      await pumpPage(tester, size: const Size(320, 568), textScale: 2);
      expect(tester.takeException(), isNull);
      await check(tester);

      await expectReachable(tester, control('check-status'));
      await expectReachable(tester, control('apply-action'));
    },
  );

  testWidgets(
    'GivenATallWindow_WhenAnUpdateIsFound_ThenEveryControlIsWholeAndTheTapTargetGuidelinesPass',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await pumpPage(tester, size: const Size(800, 1200));
        await check(tester);

        expectWholeInView(tester, {
          'check': control('check-action'),
          'apply': control('apply-action'),
          'status': control('check-status'),
        });
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    },
  );
}
