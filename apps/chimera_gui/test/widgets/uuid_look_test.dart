import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/look.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:chimera_gui/tool_page.dart';
import 'package:chimera_utilities/chimera_utilities.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The UUID page drawn from the shared pieces (plan Task 4): what its
/// behaviour tests (`uuid_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('uuid-$name'));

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
    var call = 0;
    await tester.pumpWidget(
      ChimeraApp(
        initialLocation: '/uuid/generate',
        uuidService: UuidService(
          generator: UuidGenerator.forTesting(
            randomBytes: () => List<int>.filled(16, call++),
            nowMilliseconds: () => 0x0123456789ab,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> generate(WidgetTester tester, String count) async {
    await tester.enterText(control('count'), count);
    await tester.ensureVisible(control('generate'));
    await tester.tap(control('generate'));
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    testWidgets(
      'Given${brightness.name}Theme_WhenThePageIsOpen_ThenItIsAToolPageWhoseGenerateIsThePrimaryAction',
      (tester) async {
        await pumpPage(tester, brightness: brightness);
        final theme = Theme.of(tester.element(control('generate')));
        final fill = tester
            .widget<Material>(
              find
                  .descendant(
                    of: control('generate'),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .color;

        expect(find.byType(ToolPage), findsOneWidget);
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        expect(fill, theme.colorScheme.primary);
        expect(
          tester.getTopLeft(control('version')).dx,
          tester
              .getTopLeft(
                find.descendant(
                  of: find.byType(AppBar),
                  matching: find.text('Generate UUID or GUID'),
                ),
              )
              .dx,
        );
      },
    );
  }

  testWidgets('GivenIdentifiers_WhenShown_ThenTheySitInAResultPanelInTheMono', (
    tester,
  ) async {
    await pumpPage(tester);
    await generate(tester, '5');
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
      await generate(tester, '5');
      final heading = find.descendant(
        of: find.byType(ResultPanel),
        matching: find.text('Generated identifiers'),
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
      await generate(tester, '0');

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

    for (final name in ['version', 'representation', 'count']) {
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
        await generate(tester, state == 'result' ? '5' : '0');
        await tester.ensureVisible(
          control(state == 'result' ? 'save' : 'error'),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  }
}
