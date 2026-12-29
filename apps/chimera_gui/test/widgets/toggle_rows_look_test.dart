import 'package:chimera_gui/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// A page with switch or checkbox rows and the field they stand beside.
final class _Toggles {
  const _Toggles({
    required this.route,
    required this.rows,
    required this.field,
  });

  /// The page's address.
  final String route;

  /// The page's switch and checkbox rows.
  final Finder rows;

  /// The field the rows line up with.
  final Finder field;
}

/// Every switch and checkbox row of the app stands in the fields' column:
/// its label starts at the fields' left edge and its control ends at their
/// right edge, as the JSON pages' rows do (the picture sweep found the others
/// 16 px inside on both sides).
void main() {
  Finder byKey(String key) => find.byKey(Key(key));

  final pages = <String, _Toggles>{
    'DotnetBuild': _Toggles(
      route: '/dotnet/build',
      rows: find.byType(CheckboxListTile),
      field: byKey('dotnet-solution'),
    ),
    'MinimalLibrary': _Toggles(
      route: '/dotnet/init-min',
      rows: byKey('dotnet-minimal-json-mode'),
      field: byKey('dotnet-minimal-RootFolder'),
    ),
    'DotnetProject': _Toggles(
      route: '/dotnet/init-project',
      rows: byKey('dotnet-project-nuget'),
      field: byKey('dotnet-project-parent'),
    ),
    'DotnetTag': _Toggles(
      route: '/dotnet/tag',
      rows: byKey('dotnet-tag-push'),
      field: byKey('dotnet-tag-project'),
    ),
    'Password': _Toggles(
      route: '/password/generate',
      rows: find.byType(SwitchListTile),
      field: byKey('password-length'),
    ),
    'JsonCsv': _Toggles(
      route: '/json/array-to-csv',
      rows: byKey('json-csv-headers'),
      field: byKey('json-csv-input'),
    ),
    'JsonTable': _Toggles(
      route: '/json/array-to-table',
      rows: byKey('json-table-row-numbers'),
      field: byKey('json-table-input'),
    ),
    'JsonYaml': _Toggles(
      route: '/json/to-yaml',
      rows: byKey('json-yaml-quote-strings'),
      field: byKey('json-yaml-input'),
    ),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    for (final width in [360.0, 1440.0]) {
      testWidgets(
        'Given${name}At${width.toInt()}_WhenDrawn_ThenItsToggleRowsStandInTheFieldsColumn',
        (tester) async {
          await pumpLook(
            tester,
            ChimeraApp(initialLocation: page.route),
            size: Size(width, 900),
          );
          final field = tester.getRect(page.field);
          final rows = page.rows.evaluate().length;

          expect(rows, greaterThan(0));
          for (var index = 0; index < rows; index++) {
            final row = page.rows.at(index);
            final label = find
                .descendant(of: row, matching: find.byType(Text))
                .first;
            final control = find
                .descendant(
                  of: row,
                  matching: find.byWidgetPredicate(
                    (widget) => widget is Switch || widget is Checkbox,
                  ),
                )
                .first;

            expect(
              tester.getTopLeft(label).dx,
              field.left,
              reason: 'row $index: its label starts at the field',
            );
            expect(
              tester.getTopRight(control).dx,
              field.right,
              reason: 'row $index: its control ends at the field',
            );
          }
        },
      );
    }
  }
}
