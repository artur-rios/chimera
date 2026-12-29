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
    for (final width in [360.0, 768.0, 1440.0]) {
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
          expect(tester.getSize(name).height, line);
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

  for (final locale in ['en', 'pt-BR']) {
    testWidgets(
      'GivenAWindow320WideAndDoubleText${locale}_WhenTheNameDoesNotFitBesideTheMark_ThenTheMarkStandsAboveTheNameWhole',
      (tester) async {
        await pumpHome(tester, width: 320, locale: locale, textScale: 2);

        const inset = 16.0;
        expect(bifrostPageInset(bifrostWindowClassFor(320)), inset);
        final name = find.descendant(
          of: find.byKey(const Key('app-title-heading')),
          matching: find.text(catalog.lookup(locale, 'app.name')),
        );
        final description = find.text(
          catalog.lookup(locale, 'app.description'),
        );
        final style = tester.widget<Text>(name).style!;

        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(name).height,
          style.fontSize! * style.height! * 2,
        );
        expect(tester.getTopLeft(name).dx, inset);
        expect(tester.getTopLeft(find.byKey(mark)).dx, inset);
        expect(
          tester.getBottomLeft(find.byKey(mark)).dy + BifrostSpace.s12,
          tester.getTopLeft(name).dy,
        );
        expect(tester.getTopLeft(description).dx, inset);
      },
    );
  }

  group('The rule is the measure of the name', () {
    // The width the name needs on one line at twice its size, measured, and
    // the window in which exactly [extra] px of room beside the mark are left.
    Future<void> pumpAround(
      WidgetTester tester, {
      required double extra,
    }) async {
      await pumpHome(tester, width: 320, locale: 'en', textScale: 2);
      final name = find.descendant(
        of: find.byKey(const Key('app-title-heading')),
        matching: find.text(catalog.lookup('en', 'app.name')),
      );
      final painter = TextPainter(
        text: TextSpan(
          text: catalog.lookup('en', 'app.name'),
          style: tester.widget<Text>(name).style,
        ),
        textDirection: TextDirection.ltr,
        textScaler: const TextScaler.linear(2),
      )..layout();
      final needed = painter.width;
      painter.dispose();
      final inset = bifrostPageInset(bifrostWindowClassFor(360));
      await pumpHome(
        tester,
        width: needed + BifrostSpace.s32 + BifrostSpace.s12 + 2 * inset + extra,
        locale: 'en',
        textScale: 2,
      );
    }

    testWidgets(
      'GivenAWindowLeavingTheNameItsWidthBesideTheMark_WhenHomeIsDrawn_ThenTheMarkIsBesideIt',
      (tester) async {
        await pumpAround(tester, extra: 0.5);

        final name = find.descendant(
          of: find.byKey(const Key('app-title-heading')),
          matching: find.text(catalog.lookup('en', 'app.name')),
        );
        expect(tester.takeException(), isNull);
        expect(
          tester.getTopLeft(name).dx,
          greaterThan(tester.getTopLeft(find.byKey(mark)).dx),
        );
        expect(
          tester.getCenter(find.byKey(mark)).dy,
          lessThan(tester.getBottomLeft(name).dy),
        );
      },
    );

    testWidgets(
      'GivenAWindowLeavingTheNameALittleLessThanItsWidth_WhenHomeIsDrawn_ThenTheMarkIsAboveIt',
      (tester) async {
        await pumpAround(tester, extra: -0.5);

        final name = find.descendant(
          of: find.byKey(const Key('app-title-heading')),
          matching: find.text(catalog.lookup('en', 'app.name')),
        );
        expect(tester.takeException(), isNull);
        expect(
          tester.getBottomLeft(find.byKey(mark)).dy,
          lessThanOrEqualTo(tester.getTopLeft(name).dy),
        );
        expect(
          tester.getTopLeft(name).dx,
          tester.getTopLeft(find.byKey(mark)).dx,
        );
      },
    );
  });

  group('With the system asking for bold text', () {
    // The name is measured as Text draws it: Text merges the bold weight into
    // its style when MediaQuery.boldText is true, and the face drawn at that
    // weight is not the width of the regular one.
    Future<void> pumpBoldAround(
      WidgetTester tester, {
      required double extra,
    }) async {
      Future<double> nameWidth({required bool bold}) async {
        await pumpHome(tester, width: 360, locale: 'en', textScale: 2);
        final name = find.descendant(
          of: find.byKey(const Key('app-title-heading')),
          matching: find.text(catalog.lookup('en', 'app.name')),
        );
        var style = DefaultTextStyle.of(tester.element(name)).style
            .merge(tester.widget<Text>(name).style);
        if (bold) {
          style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
        }
        final painter = TextPainter(
          text: TextSpan(text: catalog.lookup('en', 'app.name'), style: style),
          textDirection: TextDirection.ltr,
          textScaler: const TextScaler.linear(2),
        )..layout();
        final width = painter.width;
        painter.dispose();
        return width;
      }

      final regular = await nameWidth(bold: false);
      final bold = await nameWidth(bold: true);
      expect(
        (bold - regular).abs(),
        greaterThan(2),
        reason: 'the two weights are measured differently',
      );
      final inset = bifrostPageInset(bifrostWindowClassFor(360));
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(boldText: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpHome(
        tester,
        width: bold + BifrostSpace.s32 + BifrostSpace.s12 + 2 * inset + extra,
        locale: 'en',
        textScale: 2,
      );
    }

    testWidgets(
      'GivenBoldTextAndAWindowLeavingTheBoldNameItsWidth_WhenHomeIsDrawn_ThenTheNameIsOnOneLineBesideTheMark',
      (tester) async {
        await pumpBoldAround(tester, extra: 0.5);

        final name = find.descendant(
          of: find.byKey(const Key('app-title-heading')),
          matching: find.text(catalog.lookup('en', 'app.name')),
        );
        final style = tester.widget<Text>(name).style!;
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(name).height,
          style.fontSize! * style.height! * 2,
          reason: 'one line, whole',
        );
        expect(
          tester.getTopLeft(name).dx,
          greaterThan(tester.getTopLeft(find.byKey(mark)).dx),
          reason: 'the bold name fits, so the mark is beside it',
        );
      },
    );

    testWidgets(
      'GivenBoldTextAndAWindowLeavingTheBoldNameALittleLessThanItsWidth_WhenHomeIsDrawn_ThenTheNameIsOnOneLineUnderTheMark',
      (tester) async {
        // This one guards against over-correcting (the name must still go
        // under the mark when the bold width does not fit); the old
        // measurement passes it too, so it is not a test of the old fault.
        await pumpBoldAround(tester, extra: -0.5);

        final name = find.descendant(
          of: find.byKey(const Key('app-title-heading')),
          matching: find.text(catalog.lookup('en', 'app.name')),
        );
        final style = tester.widget<Text>(name).style!;
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(name).height,
          style.fontSize! * style.height! * 2,
          reason: 'one line, not broken in the word',
        );
        expect(
          tester.getBottomLeft(find.byKey(mark)).dy,
          lessThanOrEqualTo(tester.getTopLeft(name).dy),
        );
      },
    );
  });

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
