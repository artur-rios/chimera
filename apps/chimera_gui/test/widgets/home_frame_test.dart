import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/home_frame.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const content = Key('content');

  Future<void> pumpAt(
    WidgetTester tester,
    Size size,
    Widget page, {
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(theme: ChimeraTheme.light(), home: page),
    );
    await tester.pumpAndSettle();
  }

  /// A button of [label], keyed `cell-<index>`.
  Widget cell(int index, [String? label]) => ElevatedButton(
    key: Key('cell-$index'),
    onPressed: () {},
    child: Text(label ?? 'Tool $index'),
  );

  /// A panel of [count] buttons, keyed `<name>-<index>`.
  Widget panel(String name, int count) => Column(
    key: Key(name),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var index = 0; index < count; index++)
        TextButton(
          key: Key('$name-$index'),
          onPressed: () {},
          child: Text('$name $index'),
        ),
    ],
  );

  group('HomeFrame', () {
    testWidgets(
      'GivenHomeFrame_WhenBuilt_ThenItHasOneScaffoldOneScrollViewASafeAreaAndNoBar',
      (tester) async {
        await pumpAt(
          tester,
          const Size(768, 1024),
          const HomeFrame(child: SizedBox(key: content, height: 100)),
        );

        expect(find.byType(Scaffold), findsOneWidget);
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        expect(find.byType(SafeArea), findsOneWidget);
        expect(find.byType(AppBar), findsNothing);
      },
    );

    for (final (width, inset) in [
      (320.0, BifrostSizes.pageInsetCompact),
      (360.0, BifrostSizes.pageInsetCompact),
      (768.0, BifrostSizes.pageInsetMedium),
      (1024.0, BifrostSizes.pageInsetExpanded),
      (1440.0, BifrostSizes.pageInsetExpanded),
      (2000.0, BifrostSizes.pageInsetExpanded),
    ]) {
      testWidgets(
        'GivenAWindow${width.toInt()}Wide_WhenHomeFrameIsDrawn_ThenItsContentStartsAtTheInsetAndIsCappedAtTheListWidth',
        (tester) async {
          await pumpAt(
            tester,
            Size(width, 900),
            const HomeFrame(
              child: SizedBox(key: content, width: 5000, height: 100),
            ),
          );
          final box = tester.getRect(find.byKey(content));
          final room = width - 2 * inset;

          expect(box.left, inset);
          expect(
            box.width,
            room < BifrostSizes.listMax ? room : BifrostSizes.listMax,
          );
          expect(box.top, BifrostSpace.s40);
        },
      );
    }

    testWidgets(
      'GivenHomeFrame_WhenItOpens_ThenItsOwnFocusHasTheKeyboardAndTabReachesTheContent',
      (tester) async {
        await pumpAt(
          tester,
          const Size(768, 1024),
          HomeFrame(child: Column(children: [cell(0)])),
        );

        final focused = FocusManager.instance.primaryFocus;
        expect(focused, isNotNull);
        expect(focused!.context!.widget, isA<Focus>());
        expect(
          find.ancestor(
            of: find.byType(SingleChildScrollView),
            matching: find.byWidget(focused.context!.widget),
          ),
          findsOneWidget,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        expect(
          find.ancestor(
            of: find.byWidget(
              FocusManager.instance.primaryFocus!.context!.widget,
            ),
            matching: find.byKey(const Key('cell-0')),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'GivenContentTallerThanTheWindow_WhenHomeFrameIsScrolled_ThenItsEndIsReachable',
      (tester) async {
        await pumpAt(
          tester,
          const Size(320, 568),
          const HomeFrame(
            child: Column(
              children: [
                SizedBox(height: 2000),
                Text('end', key: content),
              ],
            ),
          ),
          textScale: 2,
        );
        await tester.ensureVisible(find.byKey(content));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.byKey(content)).bottom,
          lessThanOrEqualTo(568),
        );
      },
    );
  });

  group('HomeGrid', () {
    for (final (width, columns) in [
      (320.0, 1),
      (599.0, 1),
      (600.0, 2),
      (1023.0, 2),
      (1024.0, 3),
      (1439.0, 3),
      (1440.0, 4),
      (2000.0, 4),
    ]) {
      testWidgets(
        'GivenAWindow${width.toInt()}Wide_WhenHomeGridIsDrawn_ThenItHas${columns}ColumnsOfEqualCellsAndEqualGaps',
        (tester) async {
          await pumpAt(
            tester,
            Size(width, 900),
            SingleChildScrollView(
              child: HomeGrid(
                children: [for (var index = 0; index < 7; index++) cell(index)],
              ),
            ),
          );
          final cells = [
            for (var index = 0; index < 7; index++)
              tester.getRect(find.byKey(Key('cell-$index'))),
          ];
          final cellWidth = (width - (columns - 1) * HomeGrid.gap) / columns;

          expect(HomeGrid.columnsFor(bifrostWindowClassFor(width)), columns);
          for (final (index, rect) in cells.indexed) {
            final row = index ~/ columns;
            final column = index % columns;
            expect(rect.width, closeTo(cellWidth, 0.01), reason: '$index');
            expect(rect.height, greaterThanOrEqualTo(48), reason: '$index');
            expect(
              rect.left,
              closeTo(column * (cellWidth + HomeGrid.gap), 0.01),
              reason: '$index',
            );
            expect(
              rect.top,
              closeTo(row * (rect.height + HomeGrid.gap), 0.01),
              reason: '$index',
            );
          }
        },
      );
    }

    testWidgets(
      'GivenOneLabelThatWraps_WhenHomeGridIsDrawn_ThenEveryCellOfItsRowIsAsHighAsIt',
      (tester) async {
        await pumpAt(
          tester,
          const Size(1024, 900),
          SingleChildScrollView(
            child: HomeGrid(
              children: [
                cell(0),
                cell(
                  1,
                  'A label long enough to wrap onto several lines in a cell a '
                  'third of the window wide, with text at twice its size',
                ),
                cell(2),
                cell(3),
              ],
            ),
          ),
          textScale: 2,
        );
        final heights = [
          for (var index = 0; index < 4; index++)
            tester.getSize(find.byKey(Key('cell-$index'))).height,
        ];

        expect(tester.takeException(), isNull);
        expect(heights[1], greaterThan(heights[3]));
        expect(heights[0], heights[1]);
        expect(heights[2], heights[1]);
      },
    );

    testWidgets(
      'GivenAGridOfButtons_WhenTabbedThrough_ThenFocusFollowsTheChildrensOrderRowByRow',
      (tester) async {
        await pumpAt(
          tester,
          const Size(1440, 900),
          HomeFrame(
            child: HomeGrid(
              children: [for (var index = 0; index < 9; index++) cell(index)],
            ),
          ),
        );
        final visited = <int>[];
        for (var tab = 0; tab < 9; tab++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          for (var index = 0; index < 9; index++) {
            if (find
                .ancestor(
                  of: find.byWidget(
                    FocusManager.instance.primaryFocus!.context!.widget,
                  ),
                  matching: find.byKey(Key('cell-$index')),
                )
                .evaluate()
                .isNotEmpty) {
              visited.add(index);
            }
          }
        }

        expect(visited, [for (var index = 0; index < 9; index++) index]);
      },
    );
  });

  group('HomePanels', () {
    Widget panels() => HomeFrame(
      child: HomePanels(
        panelMaxWidth: 520,
        first: panel('first', 3),
        second: panel('second', 2),
      ),
    );

    for (final width in [768.0, 1024.0, 1440.0, 2000.0]) {
      testWidgets(
        'GivenAWindow${width.toInt()}Wide_WhenHomePanelsAreDrawn_ThenTheyStandSideBySideFirstAtTheStartEquallyWideAndCapped',
        (tester) async {
          await pumpAt(tester, Size(width, 900), panels());
          final first = tester.getRect(find.byKey(const Key('first')));
          final second = tester.getRect(find.byKey(const Key('second')));
          final inset = bifrostPageInset(bifrostWindowClassFor(width));

          expect(first.top, second.top);
          expect(first.left, inset);
          expect(second.left - first.right, HomePanels.gap);
          expect(first.width, second.width);
          expect(first.width, lessThanOrEqualTo(520));
        },
      );
    }

    for (final width in [768.0, 1440.0]) {
      testWidgets(
        'GivenAWindow${width.toInt()}WideAndPanelsOfUnequalContent_WhenHomePanelsAreDrawn_ThenTheShorterStretchesToTheTallersHeight',
        (tester) async {
          await pumpAt(tester, Size(width, 900), panels());
          final first = tester.getRect(find.byKey(const Key('first')));
          final second = tester.getRect(find.byKey(const Key('second')));
          final tallest = tester.getRect(find.byKey(const Key('first-2')));

          expect(first.height, second.height);
          expect(second.bottom, greaterThanOrEqualTo(tallest.bottom));
        },
      );
    }

    testWidgets(
      'GivenSideBySidePanels_WhenTheShorterGrowsPastTheTaller_ThenBothEndAtTheNewCommonHeight',
      (tester) async {
        final grown = ValueNotifier<double>(50);
        addTearDown(grown.dispose);
        await pumpAt(
          tester,
          const Size(1024, 900),
          HomeFrame(
            child: HomePanels(
              panelMaxWidth: 520,
              first: const SizedBox(key: Key('first'), height: 200),
              second: ValueListenableBuilder<double>(
                valueListenable: grown,
                builder: (context, height, _) => Column(
                  key: const Key('second'),
                  children: [SizedBox(height: height)],
                ),
              ),
            ),
          ),
        );
        expect(tester.getSize(find.byKey(const Key('second'))).height, 200);

        grown.value = 300;
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byKey(const Key('first'))).height, 300);
        expect(tester.getSize(find.byKey(const Key('second'))).height, 300);

        grown.value = 100;
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byKey(const Key('first'))).height, 200);
        expect(tester.getSize(find.byKey(const Key('second'))).height, 200);
      },
    );

    for (final width in [320.0, 360.0, 600.0, 767.0]) {
      testWidgets(
        'GivenAWindow${width.toInt()}Wide_WhenHomePanelsAreDrawn_ThenTheyAreStackedFirstAboveAndCapped',
        (tester) async {
          await pumpAt(tester, Size(width, 900), panels());
          final first = tester.getRect(find.byKey(const Key('first')));
          final second = tester.getRect(find.byKey(const Key('second')));
          final inset = bifrostPageInset(bifrostWindowClassFor(width));
          final room = width - 2 * inset;

          expect(second.top - first.bottom, HomePanels.gap);
          expect(first.left, inset);
          expect(second.left, inset);
          expect(first.width, room < 520 ? room : 520);
          expect(second.width, first.width);
        },
      );
    }

    for (final width in [360.0, 1440.0]) {
      testWidgets(
        'GivenAWindow${width.toInt()}Wide_WhenTabbedThroughHomePanels_ThenTheFirstPanelsControlsComeBeforeTheSeconds',
        (tester) async {
          await pumpAt(tester, Size(width, 900), panels());
          final visited = <String>[];
          for (var tab = 0; tab < 5; tab++) {
            await tester.sendKeyEvent(LogicalKeyboardKey.tab);
            await tester.pump();
            final focused = FocusManager.instance.primaryFocus!.context!;
            for (final key in [
              'first-0',
              'first-1',
              'first-2',
              'second-0',
              'second-1',
            ]) {
              if (find
                  .ancestor(
                    of: find.byWidget(focused.widget),
                    matching: find.byKey(Key(key)),
                  )
                  .evaluate()
                  .isNotEmpty) {
                visited.add(key);
              }
            }
          }

          expect(visited, [
            'first-0',
            'first-1',
            'first-2',
            'second-0',
            'second-1',
          ]);
        },
      );
    }
  });
}
