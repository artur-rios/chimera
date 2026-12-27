import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/confirmation_pages.dart';
import '../support/page_look.dart';

/// Data on a body line is mono (ruling C29): the release's SHA-256 inside
/// the update page's sentences and the paths the clean confirmation lists,
/// as the clean page's preview panel shows them. One text each, so screen
/// readers, `find.text` and the browser specs read the same string.
void main() {
  final checksum = 'a' * 64;
  const window = Size(1024, 768);

  testWidgets(
    'GivenAnUpdateFound_WhenItsSentenceIsShown_ThenItsSha256IsAMonoSpanOfOneText',
    (tester) async {
      await UpdateConfirmationPage().pump(tester, window);
      final line = find.descendant(
        of: find.byKey(const Key('update-check-status')),
        matching: find.byType(Text),
      );

      expect(line, findsOneWidget);
      expectMonoValue(tester, line, checksum);
      expect(
        find.text(
          'Chimera 2.0.0 is available (installed: 1.2.3, package: installer, '
          'SHA-256: $checksum). Approval is required before downloading.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'GivenTheUpdateConfirmation_WhenItOpens_ThenItsSha256IsAMonoSpanOfItsBody',
    (tester) async {
      await UpdateConfirmationPage().pump(tester, window);
      await tapInView(tester, find.byKey(const Key('update-apply-action')));
      final body = find.textContaining('will download the');

      expect(body, findsOneWidget);
      expectMonoValue(tester, body, checksum);
    },
  );

  testWidgets(
    'GivenTheCleanConfirmation_WhenItOpens_ThenItsPathsAreMonoAsInThePreview',
    (tester) async {
      await CleanConfirmationPage().pump(tester, window);
      await tapInView(tester, find.byKey(const Key('dotnet-clean-delete')));
      final listings = find.byWidgetPredicate(
        (widget) =>
            widget is SelectableText &&
            (widget.data ?? '').contains('/selected/src/Project/bin'),
      );

      expect(listings, findsNWidgets(2), reason: 'the preview and its copy');
      expectMono(tester, listings.first);
      expectMono(tester, listings.last);
    },
  );
}
