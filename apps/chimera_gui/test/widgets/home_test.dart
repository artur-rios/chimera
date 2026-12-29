import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/home_frame.dart';
import 'package:chimera_gui/look.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:chimera_platform/chimera_platform.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// Home: its heading, its 52 tool buttons in a grid, its two preference
/// panels (plan `docs/superpowers/plans/2026-12-26-bifrost-redesign.md`,
/// Task 5).
void main() {
  /// Home's buttons in today's order, each with the catalog entry of its
  /// label: the order of `Key('open-…')` in `lib/router.dart` on `develop`
  /// before the redesign (`git show develop:apps/chimera_gui/lib/router.dart`),
  /// which the browser tests and the Tab order rely on.
  const tools = <(String, String)>[
    ('open-dotnet-test', 'dotnet.testTitle'),
    ('open-dotnet-build', 'dotnet.title'),
    ('open-dotnet-clean', 'dotnetClean.title'),
    ('open-dotnet-bump', 'dotnetBump.title'),
    ('open-dotnet-init-min', 'dotnetMinimal.title'),
    ('open-type-periodic', 'typePeriodic.openAction'),
    ('open-update-check', 'update.openAction'),
    ('open-checksum-generate', 'checksumGenerate.openAction'),
    ('open-cron', 'cron.openAction'),
    ('open-json-table', 'jsonTable.openAction'),
    ('open-json-csv', 'jsonCsv.openAction'),
    ('open-json-yaml', 'jsonYaml.openAction'),
    ('open-json-format', 'jsonFormat.openAction'),
    ('open-sql-format', 'sqlFormat.openAction'),
    ('open-xml-format', 'xmlFormat.openAction'),
    ('open-date', 'date.openAction'),
    ('open-number-base', 'numberBase.openAction'),
    ('open-base64-decode', 'base64Decode.openAction'),
    ('open-base64-encode', 'base64Encode.openAction'),
    ('open-text-escape', 'textEscape.openAction'),
    ('open-text-unescape', 'textUnescape.openAction'),
    ('open-text-transform', 'textTransform.openAction'),
    ('open-text-compare', 'textCompare.openAction'),
    ('open-list-compare', 'listCompare.openAction'),
    ('open-text-analyze', 'textAnalyze.openAction'),
    ('open-certificate-inspect', 'certificateInspect.openAction'),
    ('open-certificate-convert', 'certificateConvert.openAction'),
    ('open-gzip-compress', 'gzipCompress.openAction'),
    ('open-gzip-decompress', 'gzipDecompress.openAction'),
    ('open-lorem', 'lorem.openAction'),
    ('open-password', 'password.openAction'),
    ('open-uuid', 'uuid.openAction'),
    ('open-card', 'card.openAction'),
    ('open-identity-document', 'document.openAction'),
    ('open-person', 'person.openAction'),
    ('open-hash-generate', 'hashGenerate.openAction'),
    ('open-html-encode', 'htmlEncode.openAction'),
    ('open-url-encode', 'urlEncode.openAction'),
    ('open-cipher-encode', 'cipherEncode.openAction'),
    ('open-cipher-decode', 'cipherDecode.openAction'),
    ('open-alphabet-encode', 'alphabetEncode.openAction'),
    ('open-alphabet-decode', 'alphabetDecode.openAction'),
    ('open-url-decode', 'urlDecode.openAction'),
    ('open-html-decode', 'htmlDecode.openAction'),
    ('open-jwt-create', 'jwtCreate.openAction'),
    ('open-jwt-inspect', 'jwtInspect.openAction'),
    ('open-qr-encode', 'qrEncode.openAction'),
    ('open-qr-decode', 'qrDecode.openAction'),
    ('open-dotnet-library', 'dotnetScaffold.title'),
    ('open-project-template', 'scaffold.title'),
    ('open-dotnet-tag', 'dotnetTag.title'),
    ('open-dotnet-project', 'dotnetProject.title'),
  ];
  final keys = [for (final (key, _) in tools) key];
  const catalog = MessageCatalog();

  Future<void> pumpHome(
    WidgetTester tester, {
    Size size = const Size(1440, 900),
    String locale = 'en',
    double textScale = 1,
    Brightness platform = Brightness.light,
    bool updates = true,
    PreferenceGateway? gateway,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    tester.platformDispatcher.platformBrightnessTestValue = platform;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      ChimeraApp(
        localeTag: locale,
        preferenceGateway: gateway ?? _MemoryPreferenceGateway(),
        // On, so that home shows all 52 of its buttons, as a native build.
        updateChecksEnabled: updates,
        updateChecker: () async => ChimeraSuccess<UpdateCheckResult>(
          UpdateCheckResult.current(SemanticVersion.parse('1.0.0')),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder button(String key) => find.byKey(Key(key), skipOffstage: false);

  bool focusIsWithin(WidgetTester tester, String key) {
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused == null) return false;
    return find
        .ancestor(
          of: find.byWidget(focused.widget, skipOffstage: false),
          matching: find.byKey(Key(key), skipOffstage: false),
        )
        .evaluate()
        .isNotEmpty;
  }

  test('GivenTodaysOrder_WhenRouterIsRead_ThenItsHomeKeysComeInThatOrder', () {
    final source = File('lib/router.dart').readAsStringSync();

    expect([
      for (final match in RegExp(
        r"Key\('(open-[a-z0-9-]+)'\)",
      ).allMatches(source))
        match.group(1),
    ], keys);
  });

  testWidgets(
    'GivenHome_WhenBuilt_ThenItsToolsAre52ElevatedButtonsInTodaysOrder',
    (tester) async {
      await pumpHome(tester, size: const Size(768, 1024));

      expect(
        find.byType(ElevatedButton, skipOffstage: false),
        findsNWidgets(52),
      );
      for (final key in keys) {
        expect(tester.widget(button(key)), isA<ElevatedButton>(), reason: key);
      }
      final buttons = find
          .byType(ElevatedButton, skipOffstage: false)
          .evaluate()
          .map((element) => (element.widget.key! as ValueKey<String>).value);
      expect(buttons, keys);
    },
  );

  testWidgets(
    'GivenAWebBuild_WhenHomeIsBuilt_ThenItHasNoUpdateButtonAndTheRestInOrder',
    (tester) async {
      await pumpHome(tester, updates: false);

      final buttons = find
          .byType(ElevatedButton, skipOffstage: false)
          .evaluate()
          .map((element) => (element.widget.key! as ValueKey<String>).value);
      expect(buttons, [
        for (final key in keys)
          if (key != 'open-update-check') key,
      ]);
    },
  );

  for (final locale in ['en', 'pt-BR']) {
    testWidgets(
      'Given${locale}Home_WhenItsButtonsAreRead_ThenEachIsAButtonNamedExactlyItsLabel',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          await pumpHome(tester, locale: locale);

          for (final (key, message) in tools) {
            final data = tester.getSemantics(button(key)).getSemanticsData();
            final label = catalog.lookup(locale, message);

            expect(data.label, label, reason: key);
            expect(data.value, isEmpty, reason: key);
            expect(data.hint, isEmpty, reason: key);
            expect(data.tooltip, isEmpty, reason: key);
            expect(data.flagsCollection.isButton, isTrue, reason: key);
            expect(data.hasAction(SemanticsAction.tap), isTrue, reason: key);
          }
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  testWidgets(
    'GivenHome_WhenAButtonIsLookedAt_ThenItsLabelIsAtTheStartAndAMutedChevronAtTheEnd',
    (tester) async {
      await pumpHome(tester);
      // A short label, narrower than its cell, so that where it starts
      // shows how it is aligned.
      final first = button('open-sql-format');
      final label = find.descendant(
        of: first,
        matching: find.text(catalog.lookup('en', 'sqlFormat.openAction')),
      );
      final chevron = find.descendant(
        of: first,
        matching: find.byIcon(Icons.chevron_right),
      );

      expect(chevron, findsOneWidget);
      expect(
        find.ancestor(of: chevron, matching: find.byType(ExcludeSemantics)),
        findsWidgets,
      );
      expect(
        tester.widget<Icon>(chevron).color,
        BifrostColors.of(tester.element(first)).muted,
      );
      // The label takes the room the chevron leaves, from the button's start
      // padding; the chevron ends at the end padding, as far from the edge.
      final box = tester.getRect(first);
      final words = tester.getRect(label);
      final glyph = tester.getRect(chevron);
      expect(words.left - box.left, greaterThan(0));
      expect(box.right - glyph.right, words.left - box.left);
      expect(glyph.left, greaterThan(words.right));
      // The words start where the label does (the start of a wide cell),
      // not centred in it.
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: label, matching: find.byType(RichText)),
      );
      expect(
        paragraph.getOffsetForCaret(const TextPosition(offset: 0), Rect.zero),
        Offset.zero,
      );
      final painted = paragraph.getBoxesForSelection(
        TextSelection(
          baseOffset: 0,
          extentOffset: catalog.lookup('en', 'sqlFormat.openAction').length,
        ),
      );
      expect(painted.first.left, 0);
      expect(painted.last.right, lessThan(words.width));
    },
  );

  for (final locale in ['en', 'pt-BR']) {
    testWidgets(
      'GivenNarrowWindowDoubleText${locale}_WhenALabelWrapsInAHomeButton_ThenItKeepsRoomFromTheEdgesAndTheCornersAreNotAnOval',
      (tester) async {
        await pumpHome(
          tester,
          size: const Size(320, 568),
          locale: locale,
          textScale: 2,
        );
        final first = button('open-dotnet-test');
        final label = tester.getRect(
          find.descendant(
            of: first,
            matching: find.text(catalog.lookup(locale, 'dotnet.testTitle')),
          ),
        );
        final material = find
            .descendant(of: first, matching: find.byType(Material))
            .first;
        final box = tester.getRect(material);
        final theme = Theme.of(tester.element(first));
        // The one-line radius: half the height of a one-line control, as
        // the theme sizes it.
        final radius =
            theme.elevatedButtonTheme.style!.minimumSize!
                .resolve(<WidgetState>{})!
                .height /
            2;
        final outline = tester
            .widget<Material>(material)
            .shape!
            .getOuterPath(Offset.zero & box.size);

        expect(
          label.height,
          greaterThan(2 * radius),
          reason: 'the label does not wrap onto several lines',
        );
        expect(label.top - box.top, greaterThanOrEqualTo(BifrostSpace.s8));
        expect(
          box.bottom - label.bottom,
          greaterThanOrEqualTo(BifrostSpace.s8),
        );
        // Straight edges from one radius in from each corner: an oval
        // (a radius of half the button's height) would leave these out.
        expect(outline.contains(Offset(radius, 1)), isTrue);
        expect(outline.contains(Offset(1, radius + 1)), isTrue);
        expect(
          outline.contains(Offset(box.width - radius, box.height - 1)),
          isTrue,
        );
        // Still rounded: the very corner is outside.
        expect(outline.contains(const Offset(1, 1)), isFalse);
      },
    );
  }

  for (final (width, columns) in [
    (360.0, 1),
    (768.0, 2),
    (1024.0, 3),
    (1440.0, 4),
    (2000.0, 4),
  ]) {
    testWidgets(
      'GivenAWindow${width.toInt()}Wide_WhenHomeIsDrawn_ThenItsButtonsFill${columns}ColumnsFromTheInsetWithEqualGaps',
      (tester) async {
        await pumpHome(tester, size: Size(width, 900));
        final inset = bifrostPageInset(bifrostWindowClassFor(width));
        final room = math.min(width - 2 * inset, BifrostSizes.listMax);
        final cell = (room - (columns - 1) * HomeGrid.gap) / columns;
        final rects = [for (final key in keys) tester.getRect(button(key))];

        for (final (index, rect) in rects.indexed) {
          final column = index % columns;
          expect(rect.width, closeTo(cell, 0.01), reason: keys[index]);
          expect(rect.height, greaterThanOrEqualTo(48), reason: keys[index]);
          expect(
            rect.left,
            closeTo(inset + column * (cell + HomeGrid.gap), 0.01),
            reason: keys[index],
          );
          if (column > 0) {
            expect(rect.top, rects[index - 1].top, reason: keys[index]);
            expect(rect.height, rects[index - 1].height, reason: keys[index]);
          } else if (index > 0) {
            expect(
              rect.top - rects[index - 1].bottom,
              closeTo(HomeGrid.gap, 0.01),
              reason: keys[index],
            );
          }
        }
        expect(
          rects.map((rect) => rect.right).reduce(math.max),
          lessThanOrEqualTo(inset + BifrostSizes.listMax + 0.01),
        );
      },
    );
  }

  for (final width in [360.0, 768.0, 1024.0, 1440.0]) {
    testWidgets(
      'GivenAWindow${width.toInt()}Wide_WhenTabbedFromTheFirstButton_ThenTheButtonsComeInTodaysOrderAndLanguageAfter55Tabs',
      (tester) async {
        await pumpHome(tester, size: Size(width, 900));
        final first = button(keys.first);
        Focus.of(
          tester.element(
            find.descendant(of: first, matching: find.byType(Text)),
          ),
        ).requestFocus();
        await tester.pump();

        final visited = <String>[keys.first];
        var tabs = 0;
        while (tabs < 120 && !focusIsWithin(tester, 'language-selector')) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          tabs++;
          for (final key in keys) {
            if (focusIsWithin(tester, key)) visited.add(key);
          }
        }

        expect(visited, keys);
        expect(focusIsWithin(tester, 'language-selector'), isTrue);
        // 51 Tabs through the buttons, 3 through the theme's segments, one
        // to the language selector: no focusable added or lost.
        expect(tabs, 55);
      },
    );
  }

  for (final locale in ['en', 'pt-BR']) {
    for (final platform in Brightness.values) {
      testWidgets(
        'GivenNarrowWindowDoubleText${locale}_${platform.name}_WhenHomeIsDrawn_ThenNothingOverflowsAndEveryButtonFitsTheWindow',
        (tester) async {
          await pumpHome(
            tester,
            size: const Size(320, 568),
            locale: locale,
            textScale: 2,
            platform: platform,
          );
          await tester.ensureVisible(
            find.byKey(const Key('language-selector')),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          for (final key in keys) {
            final rect = tester.getRect(button(key));
            expect(rect.left, BifrostSizes.pageInsetCompact, reason: key);
            expect(
              rect.right,
              320 - BifrostSizes.pageInsetCompact,
              reason: key,
            );
            expect(rect.height, greaterThanOrEqualTo(48), reason: key);
          }
        },
      );
    }
  }

  for (final locale in ['en', 'pt-BR']) {
    testWidgets(
      'GivenWindow768DoubleText${locale}_WhenALabelWraps_ThenItsRowGrowsTogether',
      (tester) async {
        await pumpHome(
          tester,
          size: const Size(768, 1024),
          locale: locale,
          textScale: 2,
        );

        expect(tester.takeException(), isNull);
        final rects = [for (final key in keys) tester.getRect(button(key))];
        expect(
          rects.map((rect) => rect.height).reduce(math.max),
          greaterThan(rects.map((rect) => rect.height).reduce(math.min)),
          reason: 'no label wraps: the test proves nothing',
        );
        for (var index = 1; index < rects.length; index += 2) {
          expect(rects[index].top, rects[index - 1].top, reason: keys[index]);
          expect(
            rects[index].height,
            rects[index - 1].height,
            reason: keys[index],
          );
        }
      },
    );
  }

  testWidgets(
    'GivenHome_WhenItsHeadingIsDrawn_ThenTheNameIsInTheDisplayStyleOfItsWindowClass',
    (tester) async {
      for (final (width, display) in [
        (360.0, (TextTheme t) => t.displaySmall),
        (768.0, (TextTheme t) => t.displayMedium),
        (1440.0, (TextTheme t) => t.displayLarge),
      ]) {
        await pumpHome(tester, size: Size(width, 900));
        final name = find.text(catalog.lookup('en', 'app.name'));
        final theme = Theme.of(tester.element(name));

        expect(
          tester.widget<Text>(name).style?.fontSize,
          display(theme.textTheme)?.fontSize,
          reason: '$width',
        );
      }
    },
  );

  for (final platform in Brightness.values) {
    testWidgets(
      'Given${platform.name}Theme_WhenHomeIsDrawn_ThenTheMutedPairsItComposesAreAA',
      (tester) async {
        await pumpHome(tester, platform: platform);
        final context = tester.element(button(keys.first));
        final colors = BifrostColors.of(context);
        final description = tester.widget<Text>(
          find.text(catalog.lookup('en', 'app.description')),
        );
        final chevron = tester.widget<Icon>(
          find.descendant(
            of: button(keys.first),
            matching: find.byIcon(Icons.chevron_right),
          ),
        );
        final fill = tester
            .widget<Material>(
              find
                  .descendant(
                    of: button(keys.first),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .color!;
        final page = Theme.of(context).scaffoldBackgroundColor;

        expect(description.style?.color, colors.muted);
        expect(_ratio(colors.muted, page), greaterThanOrEqualTo(4.5));
        expect(chevron.color, colors.muted);
        expect(_ratio(colors.muted, fill), greaterThanOrEqualTo(3));
      },
    );
  }

  for (final (width, sideBySide) in [
    (360.0, false),
    (767.0, false),
    (768.0, true),
    (1440.0, true),
  ]) {
    testWidgets(
      'GivenAWindow${width.toInt()}Wide_WhenHomeIsDrawn_ThenThePreferencePanelsFollowTheGrid${sideBySide ? 'SideBySide' : 'Stacked'}',
      (tester) async {
        await pumpHome(tester, size: Size(width, 900));
        final last = tester.getRect(button(keys.last));
        Rect panelOf(String key) => tester.getRect(
          find
              .ancestor(
                of: find.byKey(Key(key), skipOffstage: false),
                matching: find.byType(FocusTraversalGroup),
              )
              .first,
        );
        final theme = panelOf('theme-selector');
        final language = panelOf('language-selector');
        final inset = bifrostPageInset(bifrostWindowClassFor(width));

        expect(theme.top - last.bottom, greaterThanOrEqualTo(BifrostSpace.s40));
        expect(theme.left, inset);
        expect(theme.width, lessThanOrEqualTo(520));
        expect(language.width, theme.width);
        if (sideBySide) {
          expect(language.top, theme.top);
          expect(language.left - theme.right, HomePanels.gap);
        } else {
          expect(language.left, theme.left);
          expect(language.top - theme.bottom, HomePanels.gap);
        }
      },
    );
  }

  Rect panelOf(WidgetTester tester, String key) => tester.getRect(
    find
        .ancestor(
          of: find.byKey(Key(key), skipOffstage: false),
          matching: find.byType(FocusTraversalGroup),
        )
        .first,
  );

  testWidgets(
    'GivenAWindow768Wide_WhenHomeIsDrawn_ThenThePanelsStandOnTheGridsTwoColumns',
    (tester) async {
      await pumpHome(tester, size: const Size(768, 1024));
      final theme = panelOf(tester, 'theme-selector');
      final language = panelOf(tester, 'language-selector');
      // The last full row: a button in the first and one in the second
      // column.
      final start = tester.getRect(button(keys[keys.length - 4]));
      final end = tester.getRect(button(keys[keys.length - 3]));

      expect(start.top, end.top, reason: 'not one row');
      expect(theme.left, start.left);
      expect(theme.right, closeTo(start.right, 0.01));
      expect(language.left, closeTo(end.left, 0.01));
      expect(language.right, closeTo(end.right, 0.01));
    },
  );

  for (final width in [768.0, 1440.0]) {
    testWidgets(
      'GivenAWindow${width.toInt()}Wide_WhenHomeIsDrawn_ThenTheSideBySidePanelsAreEquallyTall',
      (tester) async {
        await pumpHome(tester, size: Size(width, 900));
        final theme = panelOf(tester, 'theme-selector');
        final language = panelOf(tester, 'language-selector');

        expect(language.top, theme.top);
        expect(language.height, theme.height);
      },
    );
  }

  // A status line changes after its choice: "saving" when the choice is
  // made, then "saved" or "not saved" when the write ends, with nothing
  // else on home changing. Each case first makes the other panel the
  // taller (its own choice, saved, adds its status), so that the panel
  // whose status grows is the shorter one: it must grow, and its
  // neighbour with it.
  for (final (key, first, then, panel, status) in [
    (
      PreferenceKey.language,
      ('theme-selector', 'Dark'),
      ('language-selector', 'Brazilian Portuguese'),
      'language-selector',
      'language-status',
    ),
    (
      PreferenceKey.theme,
      ('language-selector', 'Brazilian Portuguese'),
      ('theme-selector', 'Escuro'),
      'theme-selector',
      'theme-status',
    ),
  ]) {
    testWidgets(
      'GivenSideBySidePanelsAndDoubleText_WhenTheStatusOf${key.name}GrowsInTheShorterPanel_ThenThePanelsGrowTogetherAndHoldIt',
      (tester) async {
        final gateway = _PendingPreferenceGateway(key);
        await pumpHome(
          tester,
          size: const Size(900, 1200),
          textScale: 2,
          gateway: gateway,
        );
        Future<void> choose((String, String) choice) async {
          final segment = find.descendant(
            of: find.byKey(Key(choice.$1)),
            matching: find.text(choice.$2),
          );
          await tester.ensureVisible(segment);
          await tester.pumpAndSettle();
          await tester.tap(segment);
          await tester.pumpAndSettle();
        }

        void expectTogether() {
          expect(tester.takeException(), isNull);
          final theme = panelOf(tester, 'theme-selector');
          final language = panelOf(tester, 'language-selector');
          expect(language.top, theme.top);
          expect(language.height, theme.height);
          final line = tester.getRect(find.byKey(Key(status)));
          final holder = panelOf(tester, panel);
          expect(holder.contains(line.topLeft), isTrue, reason: '$line');
          expect(
            holder.contains(line.bottomRight - const Offset(1, 1)),
            isTrue,
            reason: '$line in $holder',
          );
        }

        await choose(first);
        await choose(then);
        expectTogether();
        final saving = tester.getSize(find.byKey(Key(status))).height;

        gateway.fail();
        await tester.pumpAndSettle();

        expect(
          tester.getSize(find.byKey(Key(status))).height,
          greaterThan(saving),
          reason: 'the status did not grow: the test proves nothing',
        );
        expectTogether();
      },
    );
  }

  // A choice the store could not keep is a warning ("… is active for this
  // session, but the preference was not saved."); "saving" and "saved" stay
  // plain. The line wraps the status's own live region, which keeps its key,
  // its text and its node, and adds nothing a screen reader or Tab reaches.
  for (final (key, selector, choice, status) in [
    (PreferenceKey.theme, 'theme-selector', 'Dark', 'theme-status'),
    (
      PreferenceKey.language,
      'language-selector',
      'Brazilian Portuguese',
      'language-status',
    ),
  ]) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'Given${brightness.name}PlatformAndAFailingStore_WhenThe${key.name}IsChosen_ThenSavingIsPlainAndNotSavedIsAWarningLine',
        (tester) async {
          final handle = tester.ensureSemantics();
          try {
            final gateway = _PendingPreferenceGateway(key);
            await pumpHome(tester, platform: brightness, gateway: gateway);
            final segment = find.descendant(
              of: find.byKey(Key(selector)),
              matching: find.text(choice),
            );
            await tester.ensureVisible(segment);
            await tester.pumpAndSettle();
            await tester.tap(segment);
            await tester.pumpAndSettle();
            final line = find.byKey(Key(status));
            Finder warning() => find.ancestor(
              of: line,
              matching: statusLines(StatusKind.warning),
            );

            expect(line, findsOneWidget);
            expect(warning(), findsNothing, reason: 'saving');

            gateway.fail();
            await tester.pumpAndSettle();
            final words = find.descendant(
              of: line,
              matching: find.byType(Text),
            );

            expect(warning(), findsOneWidget, reason: 'not saved');
            expectWarningLine(tester, words);
            expect(
              tester.getSemantics(line).label,
              tester.widget<Text>(words).data,
              reason: 'the live region still reads the whole status',
            );
            expect(
              find.descendant(of: warning(), matching: find.byType(Focus)),
              findsNothing,
              reason: 'the line adds nothing Tab reaches',
            );
          } finally {
            handle.dispose();
          }
        },
      );
    }

    testWidgets(
      'GivenAFailingStore_WhenThe${key.name}GoesFromSavingToNotSaved_ThenItsStatusKeepsItsElementAndSemanticsNode',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          final gateway = _PendingPreferenceGateway(key);
          await pumpHome(tester, gateway: gateway);
          final segment = find.descendant(
            of: find.byKey(Key(selector)),
            matching: find.text(choice),
          );
          await tester.ensureVisible(segment);
          await tester.pumpAndSettle();
          await tester.tap(segment);
          await tester.pumpAndSettle();
          final line = find.byKey(Key(status));
          final saving = line.evaluate().single;
          final node = tester.getSemantics(line).id;

          gateway.fail();
          await tester.pumpAndSettle();
          final words = find.descendant(of: line, matching: find.byType(Text));

          expectWarningLine(tester, words);
          expect(line.evaluate().single, same(saving), reason: 'element');
          expect(tester.getSemantics(line).id, node, reason: 'node');
          expect(
            tester.getSemantics(line).label,
            tester.widget<Text>(words).data,
            reason: 'the live region reads the new status',
          );
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'GivenAWorkingStore_WhenThe${key.name}IsChosen_ThenSavedStaysPlain',
      (tester) async {
        await pumpHome(tester);
        final segment = find.descendant(
          of: find.byKey(Key(selector)),
          matching: find.text(choice),
        );
        await tester.ensureVisible(segment);
        await tester.pumpAndSettle();
        await tester.tap(segment);
        await tester.pumpAndSettle();

        expect(find.byKey(Key(status)), findsOneWidget);
        expect(markedLinesAbove(find.byKey(Key(status))), findsNothing);
      },
    );
  }

  testWidgets(
    'GivenDoubleText_WhenAHomeButtonIsDrawn_ThenItsChevronKeepsTheButtonsIconSize',
    (tester) async {
      await pumpHome(tester, size: const Size(320, 568), textScale: 2);
      final chevron = find.descendant(
        of: button(keys.first),
        matching: find.byIcon(Icons.chevron_right),
      );
      final size = IconTheme.of(tester.element(chevron)).size!;

      expect(tester.getSize(chevron), Size.square(size));
    },
  );

  // The guideline sweep (plan Task 8): in `app_test.dart`'s accessible-shell
  // test, at the default 800 x 600 window, all but the first rows of tools
  // and both preference panels sit below the fold, where the tap-target
  // guidelines skip them, before the redesign as after. A window tall
  // enough for the whole of home measures every control.
  testWidgets(
    'GivenATallWindow_WhenHomeIsDrawn_ThenEveryControlIsWholeAndTheTapTargetGuidelinesPass',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await pumpHome(tester, size: const Size(800, 2400));

        expectWholeInView(tester, {
          for (final key in [
            for (final (key, _) in tools) key,
            'theme-selector',
            'language-selector',
          ])
            key: find.byKey(Key(key)),
        }, frame: find.byType(HomeFrame));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    },
  );
}

/// The contrast ratio of two opaque colours (WCAG 2.2).
double _ratio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

final class _MemoryPreferenceGateway implements PreferenceGateway {
  final Map<PreferenceKey, String> _values = <PreferenceKey, String>{};

  @override
  Future<ChimeraResult<String?>> read(PreferenceKey key) async =>
      ChimeraSuccess<String?>(_values[key]);

  @override
  Future<ChimeraResult<void>> write(PreferenceKey key, String value) async {
    _values[key] = value;
    return const ChimeraSuccess<void>(null);
  }
}

/// Stores nothing; a write of [held] waits until [fail] ends it unsaved.
final class _PendingPreferenceGateway implements PreferenceGateway {
  _PendingPreferenceGateway(this.held);

  final PreferenceKey held;
  final Completer<ChimeraResult<void>> _write =
      Completer<ChimeraResult<void>>();

  void fail() => _write.complete(
    const ChimeraFailure<void>(
      kind: FailureKind.access,
      code: 'write_failed',
      messageKey: 'error.preference.access',
    ),
  );

  @override
  Future<ChimeraResult<String?>> read(PreferenceKey key) async =>
      const ChimeraSuccess<String?>(null);

  @override
  Future<ChimeraResult<void>> write(PreferenceKey key, String value) =>
      key == held ? _write.future : Future.value(const ChimeraSuccess(null));
}
