import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:bifrost_ui/testing.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The QR encoding page's four option fields: two by two from a medium
/// window up, one under another in a compact one, where two side by side
/// cut their labels ("Foreground (#RRG…" hid the hex format asked for).
///
/// The labels are measured in the fonts the app draws them with: the test
/// engine's box font is wider than Geist.
void main() {
  const catalog = MessageCatalog();
  setUpAll(loadBifrostFonts);
  const fields = <String, String>{
    'size': 'qrEncode.sizeLabel',
    'margin': 'qrEncode.marginLabel',
    'foreground': 'qrEncode.foregroundLabel',
    'background': 'qrEncode.backgroundLabel',
  };
  Finder control(String name) => find.byKey(Key('qr-encode-$name'));

  Future<void> pumpPage(
    WidgetTester tester,
    Size size, {
    String locale = 'en',
  }) => pumpLook(
    tester,
    ChimeraApp(initialLocation: '/qr/encode', localeTag: locale),
    size: size,
  );

  for (final (locale, language) in [
    ('en', 'English'),
    ('pt-BR', 'Portuguese'),
  ]) {
    testWidgets(
      'GivenAPhoneIn${language}_WhenThePageIsOpen_ThenTheOptionsStandOneUnderAnotherWithTheirLabelsWhole',
      (tester) async {
        await pumpPage(tester, const Size(360, 760), locale: locale);
        final rects = {
          for (final name in fields.keys) name: tester.getRect(control(name)),
        };

        for (final MapEntry(key: name, value: key) in fields.entries) {
          final label = catalog.lookup(locale, key);
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.descendant(
                of: control(name),
                matching: find.text(label),
              ),
              matching: find.byType(RichText),
            ),
          );
          expect(paragraph.didExceedMaxLines, isFalse, reason: label);
          expect(rects[name]!.left, rects['size']!.left, reason: name);
          expect(rects[name]!.width, rects['size']!.width, reason: name);
        }
        final order = fields.keys.toList();
        for (var index = 1; index < order.length; index++) {
          expect(
            rects[order[index]]!.top - rects[order[index - 1]]!.bottom,
            BifrostSpace.s12,
            reason: '${order[index - 1]} then ${order[index]}',
          );
        }
      },
    );
  }

  testWidgets(
    'GivenAMediumWindow_WhenThePageIsOpen_ThenTheOptionsStandTwoByTwo',
    (tester) async {
      await pumpPage(tester, const Size(768, 1024));

      for (final (first, second) in [
        ('size', 'margin'),
        ('foreground', 'background'),
      ]) {
        final a = tester.getRect(control(first));
        final b = tester.getRect(control(second));
        expect(b.top, a.top, reason: '$first and $second share a row');
        expect(b.left - a.right, BifrostSpace.s12);
        expect(a.width, b.width);
      }
      expect(
        tester.getRect(control('foreground')).top -
            tester.getRect(control('size')).bottom,
        BifrostSpace.s12,
      );
    },
  );

  testWidgets(
    'GivenAPhone_WhenTabMovesThroughTheOptions_ThenTheirOrderIsAsBefore',
    (tester) async {
      await pumpPage(tester, const Size(360, 760));
      await tester.ensureVisible(control('size'));
      await tester.tap(control('size'));
      await tester.pumpAndSettle();

      for (final name in ['margin', 'foreground', 'background', 'submit']) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        final focused = FocusManager.instance.primaryFocus!.context!;
        var inside = false;
        focused.visitAncestorElements((element) {
          inside = element.widget.key == Key('qr-encode-$name');
          return !inside;
        });
        expect(inside, isTrue, reason: name);
      }
    },
  );
}
