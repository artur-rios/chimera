import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// A dropdown reads to assistive technology as the same one button
/// whether or not its chosen value is drawn on one line: the page's field
/// has the semantics a field with the same items, value and decoration
/// has with no `selectedItemBuilder` (the form of 9b8a7ef), closed and
/// with its menu open. A builder whose values were menu items split the
/// field into an outer button and an inner one carrying the name, and the
/// browser tests' `getByRole('button', {name})` found two.
void main() {
  const fields = <String, (String, String)>{
    'UrlEncodeMode': ('/url/encode', 'url-encode-mode'),
    'HashAlgorithm': ('/hash/generate', 'hash-generate-algorithm'),
    'DotnetConfiguration': ('/dotnet/build', 'dotnet-configuration'),
  };
  const window = Size(1024, 900);

  /// The field's semantics closed, then the field's and the menu's with
  /// the menu open.
  Future<(String, String)> describe(WidgetTester tester, Finder field) async {
    final closed = describeSemantics(tester.getSemantics(field));
    await tester.tap(field);
    await tester.pumpAndSettle();
    final menu = findSemanticsByRole(tester, SemanticsRole.menu);
    expect(menu, isNotNull, reason: 'the menu is open');
    final open = [
      describeSemantics(tester.getSemantics(field)),
      describeSemantics(menu!),
    ].join('\n');
    return (closed, open);
  }

  for (final MapEntry(key: name, value: (route, key)) in fields.entries) {
    testWidgets(
      'Given${name}_WhenReadClosedAndOpen_ThenItsSemanticsAreThoseOfTheSameDropdownWithNoSelectedItemBuilder',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpLook(
          tester,
          ChimeraApp(initialLocation: route),
          size: window,
        );
        final field = find.byKey(Key(key));
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        final button = tester.widget<DropdownButton<Object?>>(
          find.descendant(
            of: field,
            matching: find.byWidgetPredicate((w) => w is DropdownButton),
          ),
        );
        final decoration = tester
            .widget<InputDecorator>(
              find.descendant(of: field, matching: find.byType(InputDecorator)),
            )
            .decoration;
        final rect = tester.getRect(field);
        expect(button.selectedItemBuilder, isNotNull);
        final (closed, open) = await describe(tester, field);

        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          MaterialApp(
            theme: ChimeraTheme.light(),
            debugShowCheckedModeBanner: false,
            home: Material(
              child: Stack(
                children: [
                  Positioned(
                    left: rect.left,
                    top: rect.top,
                    width: rect.width,
                    child: DropdownButtonFormField<Object?>(
                      key: const Key('reference'),
                      initialValue: button.value,
                      isExpanded: button.isExpanded,
                      decoration: decoration,
                      items: button.items,
                      onChanged: (_) {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final (referenceClosed, referenceOpen) = await describe(
          tester,
          find.byKey(const Key('reference')),
        );

        expect(closed, referenceClosed, reason: 'closed');
        expect(open, referenceOpen, reason: 'with the menu open');
        semantics.dispose();
      },
    );
  }
}
