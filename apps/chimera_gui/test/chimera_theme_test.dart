import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('ChimeraTheme', () {
    test('GivenTheWeb_WhenTheThemeIsBuilt_ThenBodyTextFallsBackToRobotoThenTheBundledEmoji', () {
      for (final theme in [
        ChimeraTheme.light(web: true),
        ChimeraTheme.dark(web: true),
      ]) {
        expect(theme.textTheme.bodyMedium!.fontFamilyFallback, const [
          'packages/bifrost_ui/JetBrains Mono',
          'Roboto',
          'Noto Color Emoji',
        ]);
      }
    });

    test('GivenANativePlatform_WhenTheThemeIsBuilt_ThenBodyTextFallsBackToBifrostsMonoAlone', () {
      for (final theme in [
        ChimeraTheme.light(web: false),
        ChimeraTheme.dark(web: false),
      ]) {
        expect(theme.textTheme.bodyMedium!.fontFamilyFallback, const [
          'packages/bifrost_ui/JetBrains Mono',
        ]);
      }
    });

    test(
      'GivenThePlatform_WhenTheFallbackIsRead_ThenItIsTheWebListOnlyOnTheWeb',
      () {
        expect(chimeraFontFallbackFor(web: true), const [
          'Roboto',
          'Noto Color Emoji',
        ]);
        expect(chimeraFontFallbackFor(web: false), isEmpty);
        expect(chimeraFontFallback, chimeraFontFallbackFor(web: kIsWeb));
      },
    );

    test('GivenEitherTheme_WhenBuilt_ThenTheAccentIsChimeras', () {
      final light = ChimeraTheme.light();
      final dark = ChimeraTheme.dark();

      expect(light.brightness, Brightness.light);
      expect(
        light.extension<BifrostColors>()!.accent,
        BifrostAccents.chimera.light,
      );
      expect(dark.brightness, Brightness.dark);
      expect(
        dark.extension<BifrostColors>()!.accent,
        BifrostAccents.chimera.dark,
      );
    });

    test('GivenADesktopPlatform_WhenTheThemeIsBuilt_ThenControlsKeepTheirTouchHeight', () {
      // Chimera's controls are at least 48 px on every platform (its
      // accessibility review); Bifrost's own default is 44 px with a mouse.
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        for (final theme in [ChimeraTheme.light(), ChimeraTheme.dark()]) {
          expect(
            theme.elevatedButtonTheme.style!.minimumSize!
                .resolve(<WidgetState>{})!
                .height,
            BifrostSizes.controlTouch,
          );
        }
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('GivenTheApp_WhenStarted_ThenItTakesChimerasThemes', (
      tester,
    ) async {
      await tester.pumpWidget(const ChimeraApp(localeTag: 'en'));
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme, same(ChimeraTheme.light()));
      expect(app.darkTheme, same(ChimeraTheme.dark()));
    });
  });
}
