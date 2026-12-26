import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:bifrost_ui/testing.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Home's heading, measured in the fonts the app draws with (Geist), not
/// in the test font, whose glyphs are as wide as they are high: whether the
/// name fits on one line depends on the font's own widths.
void main() {
  setUpAll(loadBifrostFonts);

  const catalog = MessageCatalog();

  for (final locale in ['en', 'pt-BR']) {
    for (final width in [320.0, 360.0, 768.0, 1440.0]) {
      testWidgets(
        'GivenAWindow${width.toInt()}WideAndDoubleText${locale}_WhenHomeIsDrawn_ThenTheHeadingIsTheHeaderOnOneLineAtTheInset',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpWidget(ChimeraApp(localeTag: locale));
          await tester.pumpAndSettle();

          final heading = find.byKey(const Key('app-title-heading'));
          final name = find.descendant(
            of: heading,
            matching: find.text(catalog.lookup(locale, 'app.name')),
          );
          final style = tester.widget<Text>(name).style!;
          final line = style.fontSize! * style.height! * 2;

          expect(tester.takeException(), isNull);
          expect(tester.widget<Semantics>(heading).properties.header, isTrue);
          expect(tester.getSize(name).height, line, reason: 'the name wraps');
          expect(
            tester.getTopLeft(name).dx,
            bifrostPageInset(bifrostWindowClassFor(width)),
          );
          expect(
            tester.getBottomLeft(name).dy,
            lessThan(
              tester.getTopLeft(find.byKey(const Key('open-dotnet-test'))).dy,
            ),
          );
        },
      );
    }
  }
}
