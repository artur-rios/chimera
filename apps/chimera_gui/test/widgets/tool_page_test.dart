import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/tool_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const content = Key('content');
  const title = 'Encode URL';

  Future<void> pumpAt(
    WidgetTester tester,
    Size size,
    Widget page, {
    double textScale = 1,
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(theme: theme ?? ChimeraTheme.light(), home: page),
    );
    await tester.pumpAndSettle();
  }

  /// A page's own column: a field, a button and a long line, as a tool's.
  Widget column() => Column(
    key: content,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const TextField(decoration: InputDecoration(labelText: 'Text to encode')),
      ElevatedButton(onPressed: () {}, child: const Text('Encode')),
      const Text(
        'A result long enough to wrap on a narrow window with large text, '
        'so that the frame has to give it the width it has and no more.',
      ),
    ],
  );

  Finder barTitle() =>
      find.descendant(of: find.byType(AppBar), matching: find.text(title));

  testWidgets(
    'GivenAToolPage_WhenBuilt_ThenItHasOneScrollViewAndItsTitleInAnAppBar',
    (tester) async {
      await pumpAt(
        tester,
        const Size(768, 1024),
        ToolPage(title: title, child: column()),
      );

      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(barTitle(), findsOneWidget);
    },
  );

  for (final (width, inset) in [
    (360.0, BifrostSizes.pageInsetCompact),
    (768.0, BifrostSizes.pageInsetMedium),
    (1440.0, BifrostSizes.pageInsetExpanded),
  ]) {
    testWidgets(
      'GivenAWindow${width.toInt()}Wide_WhenAToolPageIsDrawn_ThenItsContentStartsUnderTheTitleAtTheInsetAndIsCapped',
      (tester) async {
        await pumpAt(
          tester,
          Size(width, 900),
          ToolPage(title: title, child: column()),
        );
        final box = tester.getRect(find.byKey(content));

        expect(box.left, inset);
        expect(tester.getTopLeft(barTitle()).dx, box.left);
        expect(box.width, lessThanOrEqualTo(720));
        expect(box.width, width - 2 * inset < 720 ? width - 2 * inset : 720);
        expect(
          box.top - tester.getRect(find.byType(AppBar)).bottom,
          BifrostSpace.s24,
        );
      },
    );
  }

  testWidgets(
    'GivenAWiderCap_WhenAToolPageIsDrawnWide_ThenTheContentTakesThatCapFromTheInset',
    (tester) async {
      await pumpAt(
        tester,
        const Size(1440, 900),
        ToolPage(title: title, maxWidth: 960, child: column()),
      );
      final box = tester.getRect(find.byKey(content));

      expect(box.left, BifrostSizes.pageInsetExpanded);
      expect(box.width, 960);
    },
  );

  for (final theme in [ChimeraTheme.light(), ChimeraTheme.dark()]) {
    testWidgets(
      'GivenNarrowLargeText${theme.brightness.name}_WhenAToolPageIsDrawn_ThenNothingOverflowsAndTheEndIsReachable',
      (tester) async {
        await pumpAt(
          tester,
          const Size(320, 568),
          ToolPage(title: title, child: column()),
          textScale: 2,
          theme: theme,
        );
        await tester.ensureVisible(find.textContaining('A result long'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.byKey(content)).right,
          lessThanOrEqualTo(320 - BifrostSizes.pageInsetCompact),
        );
      },
    );
  }

  testWidgets(
    'GivenAToolPage_WhenFocusIsCounted_ThenItAddsNoFocusableToItsChilds',
    (tester) async {
      int focusables() => FocusManager.instance.rootScope.traversalDescendants
          .where((node) => node.canRequestFocus && !node.skipTraversal)
          .length;

      await pumpAt(tester, const Size(768, 1024), Scaffold(body: column()));
      final alone = focusables();
      await pumpAt(
        tester,
        const Size(768, 1024),
        ToolPage(title: title, child: column()),
      );

      expect(focusables(), alone);
    },
  );

  testWidgets(
    'GivenALeadingButton_WhenAToolPageIsDrawn_ThenItIsInTheBarBeforeTheTitle',
    (tester) async {
      await pumpAt(
        tester,
        const Size(768, 1024),
        ToolPage(
          title: title,
          leading: IconButton(
            key: const Key('home'),
            icon: const Icon(Icons.home),
            tooltip: 'Chimera',
            onPressed: () {},
          ),
          child: column(),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byKey(const Key('home')),
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopRight(find.byKey(const Key('home'))).dx,
        lessThanOrEqualTo(tester.getTopLeft(barTitle()).dx),
      );
    },
  );

  // The update page takes the keyboard focus when it opens, as it did
  // before the redesign, so that on the desktop an arrow key moves into the
  // page at once (pinned on the page by `update_look_test.dart`).
  for (final autofocus in [true, false]) {
    testWidgets(
      'GivenAutofocus${autofocus}_WhenAToolPageOpens_Then${autofocus ? 'ANodeAroundItsScrollViewHoldsTheFocus' : 'TheRouteHoldsTheFocus'}',
      (tester) async {
        await pumpAt(
          tester,
          const Size(768, 1024),
          ToolPage(title: title, autofocus: autofocus, child: column()),
        );
        final opened = FocusManager.instance.primaryFocus!;

        if (autofocus) {
          expect(opened, isNot(isA<FocusScopeNode>()));
          final holder = opened.context!.widget;
          expect(holder, isA<Focus>());
          expect(
            find.descendant(
              of: find.byWidget(holder),
              matching: find.byType(SingleChildScrollView),
            ),
            findsOneWidget,
            reason: 'the focused node holds the page\'s scroll view',
          );
        } else {
          expect(opened, isA<FocusScopeNode>());
        }
      },
    );
  }

  testWidgets(
    'GivenAutofocus_WhenFocusIsCounted_ThenTheFrameAddsOnlyThePagesOwnNode',
    (tester) async {
      int focusables() => FocusManager.instance.rootScope.traversalDescendants
          .where((node) => node.canRequestFocus && !node.skipTraversal)
          .length;

      await pumpAt(
        tester,
        const Size(768, 1024),
        ToolPage(title: title, child: column()),
      );
      final framed = focusables();
      await pumpAt(
        tester,
        const Size(768, 1024),
        ToolPage(title: title, autofocus: true, child: column()),
      );

      expect(focusables(), framed + 1);
    },
  );
}
