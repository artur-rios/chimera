import 'package:bifrost_ui/testing.dart';
import 'package:chimera_gui/app.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// A dropdown's chosen value that does not fit its field ends in an
/// ellipsis on one line: at 320 px with text at twice its size the .NET
/// build page's configuration showed "Debug and" and the URL page's mode
/// "URL", the rest cut with no sign of it.
///
/// Measured in the fonts the app draws them with: the test engine's box
/// font is wider than Geist.
void main() {
  setUpAll(loadBifrostFonts);
  const pages = <String, (String, String, String)>{
    'DotnetBuild': (
      '/dotnet/build',
      'dotnet-configuration',
      'Debug and Release',
    ),
    'UrlEncode': ('/url/encode', 'url-encode-mode', 'URL component'),
  };

  for (final MapEntry(key: name, value: (route, key, value)) in pages.entries) {
    Finder valueIn(Finder field) =>
        find.descendant(of: field, matching: find.text(value));

    RenderParagraph paragraphOf(WidgetTester tester, Finder field) =>
        tester.renderObject<RenderParagraph>(
          find.descendant(of: valueIn(field), matching: find.byType(RichText)),
        );

    testWidgets(
      'Given${name}At320AndDoubleText_WhenDrawn_ThenItsChosenValueEndsInAnEllipsisInsideItsField',
      (tester) async {
        await pumpLook(
          tester,
          ChimeraApp(initialLocation: route),
          size: const Size(320, 568),
          textScale: 2,
        );
        final field = find.byKey(Key(key));
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        final box = tester.getRect(
          find.descendant(of: field, matching: find.byType(InputDecorator)),
        );
        final arrow = tester.getRect(
          find.descendant(
            of: field,
            matching: find.byIcon(Icons.arrow_drop_down),
          ),
        );
        final paragraph = paragraphOf(tester, field);
        final drawn = tester.getRect(valueIn(field));

        expect(paragraph.maxLines, 1);
        expect(paragraph.didExceedMaxLines, isTrue, reason: 'an ellipsis');
        expect(drawn.top, greaterThanOrEqualTo(box.top));
        expect(drawn.bottom, lessThanOrEqualTo(box.bottom));
        expect(
          drawn.right,
          lessThanOrEqualTo(arrow.left),
          reason: 'the value ends before the arrow, not under it',
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Given${name}At360_WhenDrawn_ThenItsChosenValueIsWholeAndItsMenuItemsMayWrap',
      (tester) async {
        await pumpLook(
          tester,
          ChimeraApp(initialLocation: route),
          size: const Size(360, 760),
        );
        final field = find.byKey(Key(key));

        expect(paragraphOf(tester, field).didExceedMaxLines, isFalse);

        await tester.ensureVisible(field);
        await tester.tap(field);
        await tester.pumpAndSettle();
        final inMenu = find
            .text(value)
            .evaluate()
            .map((element) => element.renderObject)
            .whereType<RenderParagraph>()
            .where((paragraph) => paragraph.maxLines == null);

        expect(inMenu, isNotEmpty, reason: 'the menu draws its items whole');
      },
    );
  }
}
