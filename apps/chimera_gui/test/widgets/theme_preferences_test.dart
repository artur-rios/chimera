import 'dart:async';

import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_platform/chimera_platform.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpTheme(
    WidgetTester tester, {
    String locale = 'en',
    required PreferenceGateway gateway,
    Size size = const Size(900, 1200),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChimeraApp(localeTag: locale, preferenceGateway: gateway),
    );
    await tester.pumpAndSettle();
  }

  Future<void> selectTheme(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.byKey(const Key('theme-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Brightness brightness(WidgetTester tester) =>
      Theme.of(tester.element(find.byKey(const Key('theme-selector'))))
          .brightness;

  Set<ThemeMode> selected(WidgetTester tester) => tester
      .widget<SegmentedButton<ThemeMode>>(
        find.byKey(const Key('theme-selector')),
      )
      .selected;

  String? focusedText(WidgetTester tester) {
    final focused = FocusManager.instance.primaryFocus?.context?.widget;
    if (focused == null) return null;
    final texts = find.descendant(
      of: find.byWidget(focused),
      matching: find.byType(Text),
    );
    if (texts.evaluate().isEmpty) return null;
    return tester.widget<Text>(texts.first).data;
  }

  bool focusIsWithin(WidgetTester tester, String key) {
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused == null) return false;
    return find
        .ancestor(
          of: find.byWidget(focused.widget),
          matching: find.byKey(Key(key)),
        )
        .evaluate()
        .isNotEmpty;
  }

  for (final locale in ['en', 'pt-BR']) {
    testWidgets(
      'Given${locale}_WhenHomeOpens_ThenLocalizedSystemLightAndDarkSelectorRenders',
      (tester) async {
        await pumpTheme(
          tester,
          locale: locale,
          gateway: _FakePreferenceGateway(),
        );

        expect(
          find.text(locale == 'en' ? 'Appearance' : 'Aparência'),
          findsOneWidget,
        );
        expect(find.text(locale == 'en' ? 'Theme' : 'Tema'), findsOneWidget);
        expect(brightness(tester), Brightness.light);
        expect(selected(tester), <ThemeMode>{ThemeMode.system});
      },
    );

    testWidgets(
      'Given${locale}StoredDark_WhenSystemSelected_ThenSystemIsStoredAndAnnounced',
      (tester) async {
        final gateway = _FakePreferenceGateway(stored: 'dark');
        await pumpTheme(tester, locale: locale, gateway: gateway);
        expect(brightness(tester), Brightness.dark);

        await selectTheme(tester, locale == 'en' ? 'System' : 'Sistema');

        expect(brightness(tester), Brightness.light);
        expect(selected(tester), <ThemeMode>{ThemeMode.system});
        expect(gateway.stored, 'system');
        expect(
          find.text(
            locale == 'en'
                ? 'System theme applied and saved.'
                : 'Tema sistema aplicado e salvo.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Given${locale}WriteFailure_WhenSystemSelected_ThenSystemAppliesAndLocalizedSessionStatusAppears',
      (tester) async {
        final gateway = _FakePreferenceGateway(
          stored: 'dark',
          writeFails: true,
        );
        await pumpTheme(tester, locale: locale, gateway: gateway);

        await selectTheme(tester, locale == 'en' ? 'System' : 'Sistema');

        expect(brightness(tester), Brightness.light);
        expect(selected(tester), <ThemeMode>{ThemeMode.system});
        expect(gateway.writes, <String>['system']);
        expect(gateway.stored, 'dark');
        expect(
          find.text(
            locale == 'en'
                ? 'System theme is active for this session, but the preference was not saved.'
                : 'O tema sistema está ativo nesta sessão, mas a preferência não foi salva.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Given${locale}WriteFailure_WhenDarkSelected_ThenDarkAppliesAndLocalizedSessionStatusAppears',
      (tester) async {
        final gateway = _FakePreferenceGateway(writeFails: true);
        await pumpTheme(tester, locale: locale, gateway: gateway);

        await selectTheme(tester, locale == 'en' ? 'Dark' : 'Escuro');
        await tester.pumpAndSettle();

        expect(brightness(tester), Brightness.dark);
        expect(gateway.writes, <String>['dark']);
        expect(
          find.text(
            locale == 'en'
                ? 'Dark theme is active for this session, but the preference was not saved.'
                : 'O tema escuro está ativo nesta sessão, mas a preferência não foi salva.',
          ),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets(
    'GivenPendingWrite_WhenDarkSelected_ThenThemeAppliesBeforePersistenceCompletes',
    (tester) async {
      final write = Completer<ChimeraResult<void>>();
      final gateway = _FakePreferenceGateway(pendingWrite: write);
      await pumpTheme(tester, gateway: gateway);

      await selectTheme(tester, 'Dark');

      expect(brightness(tester), Brightness.dark);
      expect(find.text('Applying and saving theme…'), findsOneWidget);
      write.complete(const ChimeraSuccess<void>(null));
      await tester.pumpAndSettle();
      expect(find.text('Dark theme applied and saved.'), findsOneWidget);
    },
  );

  testWidgets(
    'GivenStoredDarkTheme_WhenAppStartsAgain_ThenDarkThemeIsRestored',
    (tester) async {
      final gateway = _FakePreferenceGateway();
      await pumpTheme(tester, gateway: gateway);
      await selectTheme(tester, 'Dark');
      await tester.pumpAndSettle();
      expect(gateway.stored, 'dark');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(ChimeraApp(preferenceGateway: gateway));
      await tester.pumpAndSettle();

      expect(brightness(tester), Brightness.dark);
      expect(
        tester
            .widget<SegmentedButton<ThemeMode>>(
              find.byKey(const Key('theme-selector')),
            )
            .selected,
        <ThemeMode>{ThemeMode.dark},
      );
    },
  );

  testWidgets(
    'GivenPlatformDarkAndNothingStored_WhenAppStarts_ThenDarkFollowsSystemUntilLightIsChosen',
    (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final gateway = _FakePreferenceGateway();
      await pumpTheme(tester, gateway: gateway);

      expect(brightness(tester), Brightness.dark);
      expect(selected(tester), <ThemeMode>{ThemeMode.system});

      await selectTheme(tester, 'Light');

      expect(brightness(tester), Brightness.light);
      expect(gateway.stored, 'light');
      expect(find.text('Light theme applied and saved.'), findsOneWidget);
    },
  );

  testWidgets(
    'GivenPlatformLightAndNothingStored_WhenPlatformTurnsDark_ThenAppFollows',
    (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpTheme(tester, gateway: _FakePreferenceGateway());
      expect(brightness(tester), Brightness.light);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();

      expect(brightness(tester), Brightness.dark);
    },
  );

  testWidgets(
    'GivenInvalidStoredTheme_WhenAppStarts_ThenSystemDefaultDoesNotFail',
    (tester) async {
      await pumpTheme(
        tester,
        gateway: _FakePreferenceGateway(stored: 'future-theme'),
      );

      expect(brightness(tester), Brightness.light);
      expect(selected(tester), <ThemeMode>{ThemeMode.system});
      expect(find.byKey(const Key('theme-selector')), findsOneWidget);
      expect(find.byKey(const Key('theme-status')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'GivenUnavailableStorage_WhenAppStarts_ThenSystemAndSessionOnlyStatusRender',
    (tester) async {
      await pumpTheme(tester, gateway: _FakePreferenceGateway(readFails: true));

      expect(brightness(tester), Brightness.light);
      expect(selected(tester), <ThemeMode>{ThemeMode.system});
      expect(
        find.text(
          'System theme is active for this session, but the preference was not saved.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'GivenNarrowLargeText_WhenThemeRendered_ThenSelectorIsAccessibleWithoutOverflow',
    (tester) async {
      final semantics = tester.ensureSemantics();
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpTheme(
        tester,
        gateway: _FakePreferenceGateway(),
        size: const Size(320, 800),
      );

      final selector = find.byKey(const Key('theme-selector'));
      await tester.ensureVisible(selector);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(selector).height, greaterThanOrEqualTo(48));
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      semantics.dispose();
    },
  );

  for (final size in const [Size(320, 800), Size(900, 1200)]) {
    testWidgets(
      'GivenWidth${size.width.toInt()}AndDoubleText_WhenThemeRendered_ThenSystemLightAndDarkSegmentsAreStackedAndAtLeast48Px',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpTheme(tester, gateway: _FakePreferenceGateway(), size: size);
        final selector = find.byKey(const Key('theme-selector'));
        await tester.ensureVisible(selector);
        await tester.pumpAndSettle();

        final segments = tester
            .widget<SegmentedButton<ThemeMode>>(selector)
            .segments;
        expect(segments.map((segment) => segment.value), <ThemeMode>[
          ThemeMode.system,
          ThemeMode.light,
          ThemeMode.dark,
        ]);
        double? previousTop;
        for (final label in ['System', 'Light', 'Dark']) {
          final segment = find.ancestor(
            of: find.descendant(of: selector, matching: find.text(label)),
            matching: find.byType(TextButton),
          );
          expect(segment, findsOneWidget, reason: label);
          final rect = tester.getRect(segment);
          expect(rect.height, greaterThanOrEqualTo(48), reason: label);
          expect(rect.width, greaterThanOrEqualTo(48), reason: label);
          if (previousTop != null) {
            expect(rect.top, greaterThan(previousTop), reason: label);
          }
          previousTop = rect.top;
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'GivenHomeFirstButtonFocused_WhenTabbed_ThenThemeSegmentsComeInOrderAndLanguageIsReachedWithin120Tabs',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      // Update checks on, so that home shows all 52 of its buttons.
      await tester.pumpWidget(
        ChimeraApp(
          preferenceGateway: _FakePreferenceGateway(),
          updateChecksEnabled: true,
          updateChecker: () async => ChimeraSuccess<UpdateCheckResult>(
            UpdateCheckResult.current(SemanticVersion.parse('1.0.0')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byType(ElevatedButton, skipOffstage: false),
        findsNWidgets(52),
      );
      final first = find.byKey(const Key('open-dotnet-test'));
      Focus.of(
        tester.element(find.descendant(of: first, matching: find.byType(Text))),
      ).requestFocus();
      await tester.pump();
      expect(focusIsWithin(tester, 'open-dotnet-test'), isTrue);

      final themeStops = <String?>[];
      var tabs = 0;
      while (tabs < 120 && !focusIsWithin(tester, 'language-selector')) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        tabs++;
        if (focusIsWithin(tester, 'theme-selector')) {
          themeStops.add(focusedText(tester));
        }
      }

      expect(
        focusIsWithin(tester, 'language-selector'),
        isTrue,
        reason: 'language selector not focused after $tabs Tabs',
      );
      expect(tabs, lessThanOrEqualTo(120));
      expect(themeStops, <String>['System', 'Light', 'Dark']);
    },
  );
}

final class _FakePreferenceGateway implements PreferenceGateway {
  _FakePreferenceGateway({
    this.stored,
    this.readFails = false,
    this.writeFails = false,
    this.pendingWrite,
  });

  String? stored;
  final bool readFails;
  final bool writeFails;
  final Completer<ChimeraResult<void>>? pendingWrite;
  final List<String> writes = <String>[];

  @override
  Future<ChimeraResult<String?>> read(PreferenceKey key) async {
    if (key != PreferenceKey.theme) return const ChimeraSuccess<String?>(null);
    if (readFails) {
      return const ChimeraFailure<String?>(
        kind: FailureKind.access,
        code: 'read_failed',
        messageKey: 'error.preference.access',
      );
    }
    return ChimeraSuccess<String?>(stored);
  }

  @override
  Future<ChimeraResult<void>> write(PreferenceKey key, String value) async {
    writes.add(value);
    if (pendingWrite case final pending?) {
      final result = await pending.future;
      if (result is ChimeraSuccess<void>) stored = value;
      return result;
    }
    if (writeFails) {
      return const ChimeraFailure<void>(
        kind: FailureKind.access,
        code: 'write_failed',
        messageKey: 'error.preference.access',
      );
    }
    stored = value;
    return const ChimeraSuccess<void>(null);
  }
}
