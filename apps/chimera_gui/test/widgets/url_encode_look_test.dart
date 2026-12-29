import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/look.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:chimera_gui/tool_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The URL encoding page drawn from the shared pieces (plan Task 4): what
/// its behaviour tests (`url_encode_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('url-encode-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      ChimeraApp(
        initialLocation: '/url/encode',
        urlEncodeFilePicker: () async => const [0xc3, 0x28],
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> encode(WidgetTester tester) async {
    await tester.enterText(
      control('input'),
      'https://example.com/search?q=chimera toolbox&lang=pt-BR',
    );
    await tester.ensureVisible(control('submit'));
    await tester.tap(control('submit'));
    await tester.pumpAndSettle();
  }

  Future<void> fail(WidgetTester tester) async {
    await tester.ensureVisible(control('file'));
    await tester.tap(control('file'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(control('submit'));
    await tester.tap(control('submit'));
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    testWidgets(
      'Given${brightness.name}Theme_WhenThePageIsOpen_ThenItIsAToolPageWhoseSubmitIsThePrimaryAction',
      (tester) async {
        await pumpPage(tester, brightness: brightness);
        final theme = Theme.of(tester.element(control('submit')));
        final fill = tester
            .widget<Material>(
              find
                  .descendant(
                    of: control('submit'),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .color;

        expect(find.byType(ToolPage), findsOneWidget);
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        expect(fill, theme.colorScheme.primary);
        expect(
          tester.getTopLeft(control('input')).dx,
          tester
              .getTopLeft(
                find.descendant(
                  of: find.byType(AppBar),
                  matching: find.text('Encode URL'),
                ),
              )
              .dx,
        );
      },
    );
  }

  testWidgets('GivenAResult_WhenItIsShown_ThenItSitsInAResultPanelInTheMono', (
    tester,
  ) async {
    await pumpPage(tester);
    await encode(tester);
    final output = tester.widget<SelectableText>(control('output'));

    expect(
      find.ancestor(of: control('output'), matching: find.byType(ResultPanel)),
      findsOneWidget,
    );
    expect(
      find.ancestor(of: control('result'), matching: find.byType(ResultPanel)),
      findsNothing,
      reason: 'the panel is inside the result region, not around it',
    );
    expect(output.style!.fontFamily, BifrostTextStyles.mono.fontFamily);
  });

  testWidgets(
    'GivenAResult_WhenShown_ThenItsHeadingIsSpacedFromItsContentAsEveryPanels',
    (tester) async {
      await pumpPage(tester);
      await encode(tester);
      final heading = find.descendant(
        of: find.byType(ResultPanel),
        matching: find.text('URL encoded result'),
      );

      expect(
        tester.getTopLeft(control('output')).dy -
            tester.getBottomLeft(heading).dy,
        BifrostSpace.s8,
      );
    },
  );

  testWidgets(
    'GivenAFailure_WhenItIsShown_ThenItIsAFailureLineAroundThePagesOwnWords',
    (tester) async {
      await pumpPage(tester);
      await fail(tester);

      expect(
        find.ancestor(of: control('error'), matching: find.byType(FailureLine)),
        findsOneWidget,
      );
      expect(tester.widget<Text>(control('error')).style, isNull);
    },
  );

  testWidgets('GivenTheInputs_WhenDrawn_ThenTheThemeDrawsTheirOutline', (
    tester,
  ) async {
    await pumpPage(tester);

    for (final name in ['input', 'mode']) {
      final decorator = find.descendant(
        of: control(name),
        matching: find.byType(InputDecorator),
      );
      expect(
        tester.widget<InputDecorator>(decorator).decoration.border,
        Theme.of(tester.element(decorator)).inputDecorationTheme.border,
        reason: name,
      );
    }
  });

  for (final state in ['result', 'failure']) {
    testWidgets(
      'GivenNarrowLargeText_WhenThe${state}IsShown_ThenNothingOverflowsAndItIsReachable',
      (tester) async {
        await pumpPage(tester, size: const Size(320, 568), textScale: 2);
        if (state == 'result') {
          await encode(tester);
          await tester.ensureVisible(control('output'));
        } else {
          await fail(tester);
          await tester.ensureVisible(control('error'));
        }
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  }

  // The guideline sweep (plan Task 8): in `url_encode_test.dart`'s
  // accessibility test, at the default 800 x 600 window, the copy and save
  // buttons sit below the fold (y 728 and 784), where the tap-target
  // guidelines skip them, before the redesign as after. A window tall
  // enough for the whole page measures every control.
  testWidgets(
    'GivenATallWindow_WhenAResultIsShown_ThenEveryControlIsWholeAndTheTapTargetGuidelinesPass',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await pumpPage(tester, size: const Size(800, 1200));
        await encode(tester);

        expectWholeInView(tester, {
          for (final name in [
            'input',
            'file',
            'paste',
            'mode',
            'submit',
            'copy',
            'save',
          ])
            name: control(name),
        });
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    },
  );
}
