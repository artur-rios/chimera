import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/look.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/semantics_summary.dart';

void main() {
  final themes = <String, ThemeData>{
    'light': ChimeraTheme.light(),
    'dark': ChimeraTheme.dark(),
  };

  group('primaryActionStyle', () {
    const elevated = Key('elevated');
    const filled = Key('filled');

    Future<void> pumpPair(
      WidgetTester tester,
      ThemeData theme, {
      required bool enabled,
      FocusNode? elevatedFocus,
      FocusNode? filledFocus,
      WidgetStatesController? elevatedStates,
      WidgetStatesController? filledStates,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Builder(
                  builder: (context) => ElevatedButton(
                    key: elevated,
                    focusNode: elevatedFocus,
                    statesController: elevatedStates,
                    style: primaryActionStyle(context),
                    onPressed: enabled ? () {} : null,
                    child: const Text('Go'),
                  ),
                ),
                FilledButton(
                  key: filled,
                  focusNode: filledFocus,
                  statesController: filledStates,
                  onPressed: enabled ? () {} : null,
                  child: const Text('Go'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Material materialOf(WidgetTester tester, Key key) =>
        tester.widget<Material>(
          find
              .descendant(of: find.byKey(key), matching: find.byType(Material))
              .first,
        );

    TextStyle labelStyleOf(WidgetTester tester, Key key) => tester
        .widget<DefaultTextStyle>(
          find
              .ancestor(
                of: find.descendant(
                  of: find.byKey(key),
                  matching: find.text('Go'),
                ),
                matching: find.byType(DefaultTextStyle),
              )
              .first,
        )
        .style;

    InkWell inkOf(WidgetTester tester, Key key) => tester.widget<InkWell>(
      find.descendant(of: find.byKey(key), matching: find.byType(InkWell)),
    );

    /// What a button draws in its present state: the fill, the elevation,
    /// the shadow and tint, the shape, and the label's style.
    Map<String, Object?> drawn(WidgetTester tester, Key key) {
      final material = materialOf(tester, key);
      return {
        'color': material.color,
        'elevation': material.elevation,
        'shadowColor': material.shadowColor,
        'surfaceTintColor': material.surfaceTintColor,
        'shape': material.shape,
        'type': material.type,
        'materialTextStyle': material.textStyle,
        'label': labelStyleOf(tester, key),
        'size': tester.getSize(find.byKey(key)),
      };
    }

    for (final MapEntry(key: name, value: theme) in themes.entries) {
      for (final enabled in [true, false]) {
        testWidgets(
          'Given${name}Theme${enabled ? 'Enabled' : 'Disabled'}_WhenAnElevatedButtonTakesTheStyle_ThenItDrawsAsAFilledButton',
          (tester) async {
            await pumpPair(tester, theme, enabled: enabled);

            expect(drawn(tester, elevated), drawn(tester, filled));
            expect(materialOf(tester, elevated).elevation, 0);
          },
        );
      }

      testWidgets(
        'Given${name}Theme_WhenEachButtonIsHovered_ThenTheElevatedOneDrawsAsTheFilledOne',
        (tester) async {
          final elevatedStates = WidgetStatesController();
          final filledStates = WidgetStatesController();
          addTearDown(elevatedStates.dispose);
          addTearDown(filledStates.dispose);
          await pumpPair(
            tester,
            theme,
            enabled: true,
            elevatedStates: elevatedStates,
            filledStates: filledStates,
          );
          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          addTearDown(mouse.removePointer);
          await mouse.addPointer(location: Offset.zero);

          await mouse.moveTo(tester.getCenter(find.byKey(elevated)));
          await tester.pumpAndSettle();
          expect(elevatedStates.value, contains(WidgetState.hovered));
          final hoveredElevated = drawn(tester, elevated);
          await mouse.moveTo(tester.getCenter(find.byKey(filled)));
          await tester.pumpAndSettle();
          expect(filledStates.value, contains(WidgetState.hovered));
          expect(elevatedStates.value, isNot(contains(WidgetState.hovered)));
          final hoveredFilled = drawn(tester, filled);

          expect(hoveredElevated, hoveredFilled);
          expect(hoveredElevated['elevation'], 0);
        },
      );

      testWidgets(
        'Given${name}Theme_WhenEachButtonIsFocused_ThenTheElevatedOneDrawsAsTheFilledOne',
        (tester) async {
          FocusManager.instance.highlightStrategy =
              FocusHighlightStrategy.alwaysTraditional;
          addTearDown(
            () => FocusManager.instance.highlightStrategy =
                FocusHighlightStrategy.automatic,
          );
          final elevatedFocus = FocusNode();
          final filledFocus = FocusNode();
          addTearDown(elevatedFocus.dispose);
          addTearDown(filledFocus.dispose);
          final elevatedStates = WidgetStatesController();
          final filledStates = WidgetStatesController();
          addTearDown(elevatedStates.dispose);
          addTearDown(filledStates.dispose);
          await pumpPair(
            tester,
            theme,
            enabled: true,
            elevatedFocus: elevatedFocus,
            filledFocus: filledFocus,
            elevatedStates: elevatedStates,
            filledStates: filledStates,
          );

          elevatedFocus.requestFocus();
          await tester.pumpAndSettle();
          expect(elevatedStates.value, contains(WidgetState.focused));
          final focusedElevated = drawn(tester, elevated);
          filledFocus.requestFocus();
          await tester.pumpAndSettle();
          expect(filledStates.value, contains(WidgetState.focused));
          expect(elevatedStates.value, isNot(contains(WidgetState.focused)));
          final focusedFilled = drawn(tester, filled);

          expect(focusedElevated, focusedFilled);
          expect(focusedElevated['elevation'], 0);
        },
      );

      for (final enabled in [true, false]) {
        testWidgets(
          'Given${name}Theme${enabled ? 'Enabled' : 'Disabled'}_WhenAnElevatedButtonWithAnIconTakesTheStyle_ThenItsIconIsAFilledButtonsIcon',
          (tester) async {
            await tester.pumpWidget(
              MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Builder(
                        builder: (context) => ElevatedButton.icon(
                          key: elevated,
                          style: primaryActionStyle(context),
                          onPressed: enabled ? () {} : null,
                          icon: const Icon(Icons.download),
                          label: const Text('Go'),
                        ),
                      ),
                      FilledButton.icon(
                        key: filled,
                        onPressed: enabled ? () {} : null,
                        icon: const Icon(Icons.download),
                        label: const Text('Go'),
                      ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            IconThemeData iconOf(Key key) => IconTheme.of(
              tester.element(
                find.descendant(
                  of: find.byKey(key),
                  matching: find.byIcon(Icons.download),
                ),
              ),
            );

            expect(iconOf(elevated).color, iconOf(filled).color);
            expect(iconOf(elevated).size, iconOf(filled).size);
            expect(
              labelStyleOf(tester, elevated).color,
              labelStyleOf(tester, filled).color,
            );
          },
        );
      }

      testWidgets(
        'Given${name}Theme_WhenTheInkIsReadInEveryState_ThenTheElevatedOneTakesTheFilledOverlay',
        (tester) async {
          await pumpPair(tester, theme, enabled: true);
          final elevatedInk = inkOf(tester, elevated).overlayColor!;
          final filledInk = inkOf(tester, filled).overlayColor!;

          for (final state in [
            WidgetState.hovered,
            WidgetState.focused,
            WidgetState.pressed,
          ]) {
            expect(
              elevatedInk.resolve({state}),
              filledInk.resolve({state}),
              reason: '$state',
            );
          }
        },
      );

      testWidgets(
        'Given${name}Theme_WhenAPrimaryActionIsDisabled_ThenItIsToldFromAnEnabledOne',
        (tester) async {
          await pumpPair(tester, theme, enabled: true);
          final enabled = drawn(tester, elevated);
          await pumpPair(tester, theme, enabled: false);
          final disabled = drawn(tester, elevated);

          expect(disabled['color'], isNot(enabled['color']));
          expect(
            (disabled['label']! as TextStyle).color,
            isNot((enabled['label']! as TextStyle).color),
          );
          expect(
            (enabled['size']! as Size).height,
            greaterThanOrEqualTo(BifrostSizes.minTarget),
          );
        },
      );
    }
  });

  // A two-step page's first action, a FilledButton, steps back
  // to the tonal look once its follow-up (the primary) is shown.
  group('tonalActionStyle', () {
    const elevated = Key('elevated');
    const filled = Key('filled');

    Future<void> pumpPair(
      WidgetTester tester,
      ThemeData theme, {
      required bool enabled,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton(
                  key: elevated,
                  onPressed: enabled ? () {} : null,
                  child: const Text('Go'),
                ),
                Builder(
                  builder: (context) => FilledButton(
                    key: filled,
                    style: tonalActionStyle(context),
                    onPressed: enabled ? () {} : null,
                    child: const Text('Go'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Map<String, Object?> drawn(WidgetTester tester, Key key) {
      final material = tester.widget<Material>(
        find
            .descendant(of: find.byKey(key), matching: find.byType(Material))
            .first,
      );
      final ink = tester.widget<InkWell>(
        find.descendant(of: find.byKey(key), matching: find.byType(InkWell)),
      );
      return {
        'color': material.color,
        'elevation': material.elevation,
        'shadowColor': material.shadowColor,
        'surfaceTintColor': material.surfaceTintColor,
        'shape': material.shape,
        'label': tester
            .widget<DefaultTextStyle>(
              find
                  .ancestor(
                    of: find.descendant(
                      of: find.byKey(key),
                      matching: find.text('Go'),
                    ),
                    matching: find.byType(DefaultTextStyle),
                  )
                  .first,
            )
            .style,
        'size': tester.getSize(find.byKey(key)),
        for (final state in [
          WidgetState.hovered,
          WidgetState.focused,
          WidgetState.pressed,
        ])
          'overlay $state': ink.overlayColor?.resolve({state}),
      };
    }

    for (final MapEntry(key: name, value: theme) in themes.entries) {
      for (final enabled in [true, false]) {
        testWidgets(
          'Given${name}Theme${enabled ? 'Enabled' : 'Disabled'}_WhenAFilledButtonTakesTheStyle_ThenItDrawsAsTheThemesElevatedButton',
          (tester) async {
            await pumpPair(tester, theme, enabled: enabled);

            expect(drawn(tester, filled), drawn(tester, elevated));
          },
        );
      }

      testWidgets(
        'Given${name}Theme_WhenAFilledButtonTakesTheStyle_ThenItIsNotThePrimaryFill',
        (tester) async {
          await pumpPair(tester, theme, enabled: true);

          expect(
            drawn(tester, filled)['color'],
            isNot(theme.colorScheme.primary),
          );
        },
      );
    }
  });

  group('FailureLine and WarningLine', () {
    const host = Key('host');

    Future<void> pumpLine(
      WidgetTester tester,
      ThemeData theme,
      Widget Function(Widget child) wrap,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Semantics(
              key: host,
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  wrap(
                    Semantics(
                      liveRegion: true,
                      child: const Text(
                        'The URL encoding request is invalid.',
                        key: Key('words'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Color wordsColour(WidgetTester tester) => tester
        .widget<RichText>(
          find.descendant(
            of: find.byKey(const Key('words')),
            matching: find.byType(RichText),
          ),
        )
        .text
        .style!
        .color!;

    for (final MapEntry(key: name, value: theme) in themes.entries) {
      for (final (line, wrap) in <(String, Widget Function(Widget))>[
        ('Failure', (child) => FailureLine(child: child)),
        ('Warning', (child) => WarningLine(child: child)),
        ('Muted', (child) => MutedLine(child: child)),
      ]) {
        testWidgets(
          'Given${name}Theme${line}Line_WhenSemanticsAreRead_ThenTheyAreTheChildsAlone',
          (tester) async {
            // Disposed in `finally`, not by addTearDown: flutter_test checks
            // for a live handle when the body ends, before the tear-downs.
            final semantics = tester.ensureSemantics();
            try {
              await pumpLine(tester, theme, (child) => child);
              final alone = semanticsSummary(tester, find.byKey(host));
              await pumpLine(tester, theme, wrap);
              final lined = semanticsSummary(tester, find.byKey(host));

              expect(lined, alone);
              expect(alone, contains('isLiveRegion'));
              expect(alone, contains('The URL encoding request is invalid.'));
            } finally {
              semantics.dispose();
            }
          },
        );
      }

      testWidgets(
        'Given${name}Theme_WhenAFailureLineIsDrawn_ThenItsGlyphAndWordsAreTheErrorColour',
        (tester) async {
          await pumpLine(tester, theme, (child) => FailureLine(child: child));
          final icon = tester.widget<Icon>(find.byType(Icon));

          expect(icon.icon, Icons.error_outline);
          expect(icon.color, theme.colorScheme.error);
          expect(wordsColour(tester), theme.colorScheme.error);
          expect(
            find.ancestor(
              of: find.byType(Icon),
              matching: find.byType(ExcludeSemantics),
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'Given${name}Theme_WhenAWarningLineIsDrawn_ThenItsGlyphIsTheWarningColourAndItsWordsTheText',
        (tester) async {
          await pumpLine(tester, theme, (child) => WarningLine(child: child));
          final icon = tester.widget<Icon>(find.byType(Icon));

          expect(icon.icon, Icons.warning_amber_outlined);
          expect(icon.color, theme.extension<BifrostColors>()!.warning);
          expect(wordsColour(tester), theme.colorScheme.onSurface);
          expect(
            find.ancestor(
              of: find.byType(Icon),
              matching: find.byType(ExcludeSemantics),
            ),
            findsOneWidget,
          );
        },
      );
      testWidgets(
        'Given${name}Theme_WhenAMutedLineIsDrawn_ThenItsWordsAreTheMutedColourWithNoGlyph',
        (tester) async {
          await pumpLine(tester, theme, (child) => MutedLine(child: child));

          expect(wordsColour(tester), theme.extension<BifrostColors>()!.muted);
          expect(find.byType(Icon), findsNothing);
          expect(
            tester.widget<Text>(find.byKey(const Key('words'))).style,
            isNull,
          );
        },
      );
    }

    testWidgets(
      'GivenNarrowLargeText_WhenALongFailureLineIsDrawn_ThenItWrapsWithoutOverflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpLine(
          tester,
          ChimeraTheme.light(),
          (child) => FailureLine(child: child),
        );

        expect(tester.takeException(), isNull);
        final glyph = tester.getRect(find.byType(Icon));
        final words = tester.getRect(find.byKey(const Key('words')));
        expect(glyph.right, lessThan(words.left));
        expect(glyph.top, words.top);
      },
    );
  });

  group('monoOf', () {
    Future<TextStyle> monoUnder(WidgetTester tester, ThemeData theme) async {
      late TextStyle style;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              style = monoOf(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      return style;
    }

    testWidgets(
      'GivenTheWeb_WhenMonoIsRead_ThenItFallsBackToBifrostsMonoThenRobotoThenTheBundledEmoji',
      (tester) async {
        for (final theme in [
          ChimeraTheme.light(web: true),
          ChimeraTheme.dark(web: true),
        ]) {
          final mono = await monoUnder(tester, theme);

          expect(mono.fontFamilyFallback, [
            ...?BifrostTextStyles.mono.fontFamilyFallback,
            ...chimeraFontFallbackFor(web: true),
          ]);
          expect(mono.fontFamilyFallback, const [
            'packages/bifrost_ui/JetBrains Mono',
            'Roboto',
            'Noto Color Emoji',
          ]);
        }
      },
    );

    testWidgets(
      'GivenANativePlatform_WhenMonoIsRead_ThenItFallsBackToBifrostsMonoAlone',
      (tester) async {
        final mono = await monoUnder(tester, ChimeraTheme.light(web: false));

        expect(mono.fontFamilyFallback, const [
          'packages/bifrost_ui/JetBrains Mono',
        ]);
      },
    );

    testWidgets(
      'GivenAThemeWithoutFallback_WhenMonoIsRead_ThenItKeepsTheMonosOwn',
      (tester) async {
        final mono = await monoUnder(tester, ThemeData());

        expect(ThemeData().textTheme.bodyMedium!.fontFamilyFallback, isNull);
        expect(
          mono.fontFamilyFallback,
          BifrostTextStyles.mono.fontFamilyFallback,
        );
      },
    );

    testWidgets(
      'GivenEitherTheme_WhenMonoIsRead_ThenItIsBifrostsMonoInTheAmbientColour',
      (tester) async {
        for (final theme in themes.values) {
          final mono = await monoUnder(tester, theme);

          expect(mono.fontFamily, BifrostTextStyles.mono.fontFamily);
          expect(mono.fontSize, BifrostTextStyles.mono.fontSize);
          expect(mono.color, isNull);
          expect(mono.inherit, isTrue);
        }
      },
    );
  });

  group('oneLineSelection', () {
    const long = 'A chosen value far too long for the field it is drawn in';

    Future<void> pumpDropdown(WidgetTester tester) async {
      tester.view.physicalSize = const Size(240, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final items = [
        const DropdownMenuItem(value: 'long', child: Text(long)),
        const DropdownMenuItem(value: 'short', child: Text('Short')),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: ChimeraTheme.light(),
          home: Scaffold(
            body: DropdownButtonFormField<String>(
              key: const Key('dropdown'),
              initialValue: 'long',
              isExpanded: true,
              items: items,
              selectedItemBuilder: oneLineSelection(items),
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    List<RenderParagraph> paragraphsOf(String text) => find
        .text(text)
        .evaluate()
        .map((element) => element.renderObject)
        .whereType<RenderParagraph>()
        .toList();

    testWidgets(
      'GivenAValueTooLongForItsField_WhenChosen_ThenItIsDrawnOnOneLineEndingInAnEllipsis',
      (tester) async {
        await pumpDropdown(tester);
        final value = paragraphsOf(long).single;

        expect(value.maxLines, 1);
        expect(value.softWrap, isFalse);
        expect(value.overflow, TextOverflow.ellipsis);
        expect(value.didExceedMaxLines, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'GivenTheMenuIsOpen_WhenItsItemsAreDrawn_ThenTheyStayWholeAndMayWrap',
      (tester) async {
        await pumpDropdown(tester);
        await tester.tap(find.byKey(const Key('dropdown')));
        await tester.pumpAndSettle();
        final menu = paragraphsOf(long).where((p) => p.maxLines == null);

        expect(menu, isNotEmpty);
        expect(menu.first.didExceedMaxLines, isFalse);
      },
    );

    testWidgets(
      'GivenItems_WhenTheirValuesAreBuilt_ThenThereIsOnePerItemAlignedAsItIsAndNoneIsAButton',
      (tester) async {
        final items = [
          const DropdownMenuItem(
            value: 1,
            alignment: AlignmentDirectional.center,
            child: Text('One'),
          ),
          const DropdownMenuItem(value: 2, enabled: false, child: Text('Two')),
        ];
        late List<Widget> values;
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (context) {
                values = oneLineSelection(items)(context);
                return Column(children: values);
              },
            ),
          ),
        );

        expect(values, hasLength(2));
        for (final (index, value) in values.indexed) {
          final drawn = find.byWidget(value);
          final align = tester.widget<Align>(
            find.descendant(of: drawn, matching: find.byType(Align)).first,
          );
          expect(align.alignment, items[index].alignment);
          expect(tester.getSize(drawn).height, kMinInteractiveDimension);
          expect(
            find.descendant(
              of: drawn,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is DropdownMenuItem ||
                    (widget is Semantics && widget.properties.button != null),
              ),
            ),
            findsNothing,
            reason: 'the dropdown itself is the button',
          );
        }
      },
    );
  });

  group('FieldPair', () {
    const first = Key('first');
    const second = Key('second');
    const root = Key('root');

    /// A field whose natural width is [width]: what a dropdown reports from
    /// its widest value.
    Widget field(Key key, String label, double width) => Semantics(
      key: key,
      container: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: SizedBox(width: width, height: 48),
      ),
    );

    /// Pumps [pair] in a [window]-wide window, in a column [column] wide
    /// (a page's content), with text at [textScale] and in [direction].
    Future<void> pumpPair(
      WidgetTester tester,
      Widget pair, {
      double window = 768,
      double column = 720,
      double textScale = 1,
      TextDirection direction = TextDirection.ltr,
    }) async {
      tester.view.physicalSize = Size(window, 600);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: ChimeraTheme.light(),
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              body: Align(
                alignment: AlignmentDirectional.topStart,
                child: SizedBox(
                  width: column,
                  child: Semantics(
                    key: root,
                    container: true,
                    explicitChildNodes: true,
                    textDirection: direction,
                    child: pair,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'GivenTwoFieldsThatFitHalfTheColumn_WhenTheWindowIsMediumOrWider_ThenTheyShareARowEachHalfWide',
      (tester) async {
        await pumpPair(
          tester,
          FieldPair(
            first: field(first, 'Cipher', 300),
            second: field(second, 'Policy', 356),
          ),
        );

        final one = tester.getRect(find.byKey(first));
        final two = tester.getRect(find.byKey(second));
        const half = (720 - BifrostSpace.s8) / 2;
        expect(one.width, half);
        expect(two.width, half);
        expect(one.left, 0);
        expect(two.left - one.right, BifrostSpace.s8);
        expect(two.top, one.top);
        expect(tester.getSize(find.byType(FieldPair)), const Size(720, 48));
        expect(find.byKey(second).hitTestable(), findsOneWidget);
      },
    );

    testWidgets(
      'GivenAFieldWiderThanHalfTheColumn_WhenLaidOut_ThenTheyStackFullWidth',
      (tester) async {
        await pumpPair(
          tester,
          FieldPair(
            first: field(first, 'Cipher', 300),
            second: field(second, 'Policy', 357),
          ),
        );

        final one = tester.getRect(find.byKey(first));
        final two = tester.getRect(find.byKey(second));
        expect(one.width, 720);
        expect(two.width, 720);
        expect(two.left, one.left);
        expect(two.top - one.bottom, BifrostSpace.s8);
        expect(
          tester.getSize(find.byType(FieldPair)),
          const Size(720, 48 + BifrostSpace.s8 + 48),
        );
      },
    );

    testWidgets(
      'GivenACompactWindow_WhenTwoShortFieldsAreLaidOut_ThenTheyStackAsBifrostAsks',
      (tester) async {
        await pumpPair(
          tester,
          FieldPair(
            first: field(first, 'Cipher', 100),
            second: field(second, 'Policy', 100),
          ),
          window: 360,
          column: 328,
        );

        final one = tester.getRect(find.byKey(first));
        final two = tester.getRect(find.byKey(second));
        expect(one.width, 328);
        expect(two.top - one.bottom, BifrostSpace.s8);
      },
    );

    testWidgets(
      'GivenLargerText_WhenTheFieldsNoLongerFitHalfTheColumn_ThenTheyStack',
      (tester) async {
        Widget pair() => const FieldPair(
          first: Text('Keep these symbols', key: first),
          second: Text('Drop these symbols', key: second),
        );
        await pumpPair(tester, pair());
        expect(
          tester.getRect(find.byKey(second)).top,
          tester.getRect(find.byKey(first)).top,
          reason: 'side by side at the normal size',
        );

        await pumpPair(tester, pair(), textScale: 2);

        expect(
          tester.getRect(find.byKey(second)).top,
          greaterThan(tester.getRect(find.byKey(first)).bottom),
          reason: 'one under the other at twice the size',
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'GivenRightToLeftText_WhenTheFieldsShareARow_ThenTheFirstIsAtTheStart',
      (tester) async {
        await pumpPair(
          tester,
          FieldPair(
            first: field(first, 'Cipher', 100),
            second: field(second, 'Policy', 100),
          ),
          direction: TextDirection.rtl,
        );

        final one = tester.getRect(find.byKey(first));
        final two = tester.getRect(find.byKey(second));
        expect(one.right, tester.getRect(find.byType(FieldPair)).right);
        expect(one.left - two.right, BifrostSpace.s8);
      },
    );

    /// The labels under [root] in the order assistive technology walks them,
    /// which follows where the fields are drawn and the reading direction (the
    /// order of the child list, which `semanticsSummary` shows, does not).
    List<String> readingOrder(WidgetTester tester) => [
      for (final node
          in tester
              .getSemantics(find.byKey(root))
              .debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder))
        node.label,
    ];

    for (final (layout, width) in [('row', 100.0), ('stack', 400.0)]) {
      for (final direction in TextDirection.values) {
        testWidgets(
          'GivenThe${layout}LayoutIn${direction.name}_WhenRead_ThenThePairAddsNoSemanticsNodeAndKeepsTheFieldsInTheirOrder',
          (tester) async {
            await pumpPair(
              tester,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  field(first, 'Cipher', width),
                  const SizedBox(height: BifrostSpace.s8),
                  field(second, 'Policy', width),
                ],
              ),
              direction: direction,
            );
            final stacked = semanticsSummary(tester, find.byKey(root));
            expect(readingOrder(tester), ['Cipher', 'Policy']);

            await pumpPair(
              tester,
              FieldPair(
                first: field(first, 'Cipher', width),
                second: field(second, 'Policy', width),
              ),
              direction: direction,
            );

            expect(
              tester.getRect(find.byKey(second)).top ==
                  tester.getRect(find.byKey(first)).top,
              layout == 'row',
              reason: 'the layout under test',
            );
            expect(semanticsSummary(tester, find.byKey(root)), stacked);
            expect(stacked, contains('label="Cipher"'));
            expect(
              stacked.indexOf('label="Cipher"'),
              lessThan(stacked.indexOf('label="Policy"')),
            );
            expect(readingOrder(tester), ['Cipher', 'Policy']);
          },
        );
      }
    }

    testWidgets(
      'GivenAMountedPair_WhenTheWindowCrosses600PxAndBack_ThenTheFieldsShareARowAndStackAgain',
      (tester) async {
        // The column keeps its width, so only the window class can move them.
        await pumpPair(
          tester,
          FieldPair(
            first: field(first, 'Cipher', 100),
            second: field(second, 'Policy', 100),
          ),
          window: 599,
          column: 328,
        );
        final mounted = tester.renderObject(find.byKey(first));

        void expectStacked() {
          expect(
            tester.getRect(find.byKey(first)),
            const Rect.fromLTWH(0, 0, 328, 48),
          );
          expect(
            tester.getRect(find.byKey(second)),
            const Rect.fromLTWH(0, 48 + BifrostSpace.s8, 328, 48),
          );
        }

        expectStacked();

        tester.view.physicalSize = const Size(600, 600);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byKey(first)),
          const Rect.fromLTWH(0, 0, 160, 48),
        );
        expect(
          tester.getRect(find.byKey(second)),
          const Rect.fromLTWH(160 + BifrostSpace.s8, 0, 160, 48),
        );

        tester.view.physicalSize = const Size(599, 600);
        await tester.pumpAndSettle();
        expectStacked();
        expect(tester.renderObject(find.byKey(first)), same(mounted));
      },
    );

    testWidgets(
      'GivenAMountedPairInARow_WhenTheTextDirectionFlips_ThenTheFieldsSwapSides',
      (tester) async {
        Future<void> pumpIn(TextDirection direction) => pumpPair(
          tester,
          FieldPair(
            first: field(first, 'Cipher', 100),
            second: field(second, 'Policy', 100),
          ),
          direction: direction,
        );
        const half = (720 - BifrostSpace.s8) / 2;

        /// Where [key]'s field starts, from the pair's left edge.
        double left(Key key) =>
            tester.getRect(find.byKey(key)).left -
            tester.getRect(find.byType(FieldPair)).left;

        await pumpIn(TextDirection.ltr);
        final mounted = tester.renderObject(find.byKey(first));
        expect(left(first), 0);
        expect(left(second), half + BifrostSpace.s8);

        await pumpIn(TextDirection.rtl);
        expect(left(first), half + BifrostSpace.s8);
        expect(left(second), 0);
        expect(
          tester.getRect(find.byKey(second)).top,
          tester.getRect(find.byKey(first)).top,
        );

        await pumpIn(TextDirection.ltr);
        expect(left(first), 0);
        expect(left(second), half + BifrostSpace.s8);
        expect(tester.renderObject(find.byKey(first)), same(mounted));
      },
    );
  });
}
