import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:bifrost_ui/testing.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The brand mark beside home's heading: Bifrost's tile for Chimera, 32 px,
/// at the start of the heading's block and centred on the name's first line.
/// Measured in the fonts the app draws with, as the heading's own test is.
void main() {
  setUpAll(loadBifrostFonts);

  const catalog = MessageCatalog();
  const mark = Key('home-mark');

  Future<void> pumpHome(
    WidgetTester tester, {
    required double width,
    required String locale,
    double textScale = 1,
    Brightness? brightness,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    if (brightness != null) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(ChimeraApp(localeTag: locale));
    await tester.pumpAndSettle();
  }

  for (final locale in ['en', 'pt-BR']) {
    for (final width in [320.0, 360.0, 768.0, 1440.0]) {
      testWidgets(
        'GivenAWindow${width.toInt()}WideAndDoubleText${locale}_WhenHomeIsDrawn_ThenTheMarkIsWhereTheHeadingWasAndTheNameFollowsIt',
        (tester) async {
          await pumpHome(tester, width: width, locale: locale, textScale: 2);

          final inset = bifrostPageInset(bifrostWindowClassFor(width));
          final name = find.descendant(
            of: find.byKey(const Key('app-title-heading')),
            matching: find.text(catalog.lookup(locale, 'app.name')),
          );
          final description = find.text(
            catalog.lookup(locale, 'app.description'),
          );
          final style = tester.widget<Text>(name).style!;
          final line = style.fontSize! * style.height! * 2;
          // The 44 px the mark and its gap take leave a 320 px window's
          // name (twice its size) too narrow for one line: it wraps there,
          // within its block, and nothing overflows.
          final lines = width == 320 ? 2 : 1;

          expect(tester.takeException(), isNull);
          expect(tester.getSize(find.byKey(mark)), const Size(32, 32));
          expect(tester.getTopLeft(find.byKey(mark)).dx, inset);
          expect(
            tester.getTopLeft(name).dx,
            inset + BifrostSpace.s32 + BifrostSpace.s12,
          );
          expect(
            tester.getTopLeft(description).dx,
            tester.getTopLeft(name).dx,
            reason: 'the description stays under the name',
          );
          expect(
            tester.getCenter(find.byKey(mark)).dy,
            closeTo(tester.getTopLeft(name).dy + line / 2, 0.5),
            reason: "centred on the name's first line",
          );
          expect(tester.getSize(name).height, line * lines);
          expect(
            tester.getBottomLeft(description).dy,
            lessThan(
              tester.getTopLeft(find.byKey(const Key('open-dotnet-test'))).dy,
            ),
          );
        },
      );
    }
  }

  testWidgets(
    'GivenHome_WhenItsSemanticsAreRead_ThenTheMarkIsExcludedAndTheHeadingStaysTheHeader',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpHome(tester, width: 1440, locale: 'en');

      final image = tester.widget<Image>(find.byKey(mark));
      expect(image.excludeFromSemantics, isTrue);
      expect(image.image, isA<AssetImage>());
      expect((image.image as AssetImage).assetName, 'assets/brand/mark.png');
      final heading = tester.widget<Semantics>(
        find.byKey(const Key('app-title-heading')),
      );
      expect(heading.properties.header, isTrue);
      expect(
        tester.getSemantics(find.byKey(const Key('app-title-heading'))).label,
        catalog.lookup('en', 'app.name'),
      );
      semantics.dispose();
    },
  );

  testWidgets(
    'GivenHome_WhenTheMarkIsLookedFor_ThenNothingAroundItTakesFocus',
    (tester) async {
      await pumpHome(tester, width: 1440, locale: 'en');

      final heading = find
          .ancestor(of: find.byKey(mark), matching: find.byType(Row))
          .first;
      expect(
        find.descendant(of: heading, matching: find.byType(Focus)),
        findsNothing,
      );
      expect(
        find.descendant(of: heading, matching: find.byType(InkWell)),
        findsNothing,
      );
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'Given${brightness.name}Theme_WhenHomeIsDrawn_ThenTheMarkIsTheSameTile',
      (tester) async {
        await pumpHome(
          tester,
          width: 360,
          locale: 'en',
          brightness: brightness,
        );

        // The tile is dark in both themes and carries its own edge: no tint,
        // no colour filter is put on it.
        final image = tester.widget<Image>(find.byKey(mark));
        expect(image.color, isNull);
        expect(image.colorBlendMode, isNull);
        expect(image.fit, isNull);
      },
    );
  }
}
