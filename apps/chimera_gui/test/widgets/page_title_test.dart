import 'package:bifrost_ui/testing.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// A page whose title is too wide for one line of a phone's bar.
final class _LongTitle {
  const _LongTitle({
    required this.route,
    required this.title,
    required this.first,
  });

  /// The page's address.
  final String route;

  /// The catalog key of the page's title.
  final String title;

  /// The page's first control.
  final Finder first;
}

/// Bifrost's page bar wraps a plain `Text` title too wide for one line onto
/// a second in a compact window (0.3.0): the longest titles of the app are
/// read whole at 360 px, in both languages, inside the bar (a title that
/// grew the words past the bar's bottom would be read whole and still be
/// cut), and the form still starts under the bar. The type-periodic page has
/// a leading home button, which leaves its title less room.
///
/// The titles are measured in the fonts the app draws them with: the test
/// engine's box font is wider than Geist, and a title it cannot fit on two
/// lines is cut where the app's is not.
void main() {
  const catalog = MessageCatalog();
  setUpAll(loadBifrostFonts);
  final pages = <String, _LongTitle>{
    'DotnetTest': _LongTitle(
      route: '/dotnet/test',
      title: 'dotnet.testTitle',
      first: find.byKey(const Key('dotnet-test-base')),
    ),
    'IdentityDocument': _LongTitle(
      route: '/document/generate',
      title: 'document.pageTitle',
      first: find.byKey(const Key('identity-document-locale')),
    ),
    'TypePeriodic': _LongTitle(
      route: '/terminal/type-periodic',
      title: 'typePeriodic.pageTitle',
      first: find.byType(TextField),
    ),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    for (final (locale, language) in [
      ('en', 'English'),
      ('pt-BR', 'Portuguese'),
    ]) {
      testWidgets(
        'Given${name}In${language}At360_WhenOpen_ThenItsTitleIsWholeInsideTheBarAndTheFormStartsUnderIt',
        (tester) async {
          await pumpLook(
            tester,
            ChimeraApp(initialLocation: page.route, localeTag: locale),
            size: const Size(360, 760),
          );
          final title = catalog.lookup(locale, page.title);
          final drawn = find.descendant(
            of: find.byType(AppBar),
            matching: find.text(title),
          );
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: drawn, matching: find.byType(RichText)),
          );
          final bar = tester.getRect(find.byType(AppBar));
          final words = tester.getRect(drawn);

          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: 'the title "$title" is drawn whole',
          );
          expect(words.top, greaterThanOrEqualTo(bar.top), reason: 'top');
          expect(words.bottom, lessThanOrEqualTo(bar.bottom), reason: 'bottom');
          expect(words.left, greaterThanOrEqualTo(bar.left), reason: 'left');
          expect(words.right, lessThanOrEqualTo(bar.right), reason: 'right');
          expect(
            tester.getTopLeft(page.first).dy,
            greaterThanOrEqualTo(tester.getBottomLeft(find.byType(AppBar)).dy),
            reason: 'the first control is under the bar',
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
