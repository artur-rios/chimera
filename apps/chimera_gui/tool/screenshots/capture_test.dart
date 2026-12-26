// Captures the application's states, in both themes and three window sizes,
// and a few of them in a small window with large text, as PNG files. From
// apps/chimera_gui:
//
//   flutter test tool/screenshots/capture_test.dart --dart-define=SHOTS=before
//
// The files are written to `build/screenshots/<SHOTS>/`:
// `<state>_<light|dark>_<360|768|1440>.png` for every state (`screens.dart`),
// and `small/<state>_<light|dark>_320x2.png` for the states marked small. A
// layout overflow is drawn as it overflows and listed in `overflows.txt`, and
// anything else the application reports or throws is listed in
// `exceptions.txt`; neither fails the run, which exists to show the
// application as it is. A capture fails, and leaves no picture, only when its
// state could not be reached (see `screens.dart`). One test per capture:
// `--plain-name <state>` runs one state's.
//
// The windows are 360 x 760, 768 x 1024 and 1440 x 900 at one pixel per
// logical pixel, and the small one 320 x 568 with text at twice its size.
// The main windows show a page from its top (or the place a scrolled state
// names); the small one scrolls the widget that names the state (its first
// asserted key, see `namingWidget`) into view, as a person would. Wherever
// that widget is still outside the window, the capture is listed in
// `offscreen.txt`, and in the small window it fails.
// Every capture is drawn as Linux (a widget test's default platform is
// Android; the application ships for the web, Linux and Windows), in the
// theme the capture names, set both ways the application can read it: the
// stored preference (`light` or `dark`) and the platform's brightness.
//
// What the pictures cannot show:
// - Emoji: the bundled `Noto Color Emoji` is not loaded (see
//   `loadScreenshotFonts`), and no state types one.
// - The web build's own fallbacks: on the web the theme names Roboto and then
//   the emoji font after Bifrost's JetBrains Mono; here text is Bifrost's
//   Geist, and JetBrains Mono for what Geist lacks, as on Linux and Windows.
// - A native page's work: no process runs. The forms are the real pages; a
//   page running, failing, asking for confirmation or refused on the web is
//   the page pumped with a fake service or `supported: false`, in the theme
//   the app resolved (`screens.dart`).
//
// The harness lives outside `test/` on purpose: `flutter test test`,
// `tool/run_gui_tests.dart` and `ci/accessibility-performance.sh` read `test/`
// (and `integration_test/`) only, so no check runs it, and it asserts nothing
// about the look.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'screens.dart';
import 'screenshot_support.dart';

const List<Size> _sizes = <Size>[
  Size(360, 760),
  Size(768, 1024),
  Size(1440, 900),
];

const Size _smallSize = Size(320, 568);

const List<Brightness> _themes = <Brightness>[
  Brightness.light,
  Brightness.dark,
];

void main() {
  final bannerAllowed = WidgetsApp.debugAllowBannerOverride;
  setUpAll(() async {
    requireApplicationRoot();
    // The debug banner is not part of what the app looks like.
    WidgetsApp.debugAllowBannerOverride = false;
    await loadScreenshotFonts();
    await Fixtures.load();
    clearRecordedFaults();
  });
  tearDownAll(() {
    WidgetsApp.debugAllowBannerOverride = bannerAllowed;
    reportRecordedFaults();
  });

  for (final screen in screens) {
    for (final brightness in _themes) {
      for (final size in _sizes) {
        _shoot(screen, brightness, size, small: false);
      }
    }
  }
  for (final screen in screens.where((screen) => screen.small)) {
    for (final brightness in _themes) {
      _shoot(screen, brightness, _smallSize, small: true);
    }
  }
}

/// Draws [screen] in the theme [brightness] and window [size], and writes
/// it to the set's folder (`small/` for the small window).
void _shoot(
  Screen screen,
  Brightness brightness,
  Size size, {
  required bool small,
}) {
  final folder = small ? 'small/' : '';
  final window = small ? '${size.width.round()}x2' : '${size.width.round()}';
  final shot = captureName(screen.name, brightness, window);

  testWidgets(shot, (tester) async {
    // flutter_test paints every elevation shadow as a solid black outline;
    // the application draws a soft one. Put back before the framework checks
    // its debug variables.
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    if (small) {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    discardCapture(folder, shot);

    // What the framework reports while the state is reached and drawn is
    // kept here and listed below, rather than failing the test.
    final reported = <FlutterErrorDetails>[];
    final faults = <String>[];
    final handler = FlutterError.onError;
    FlutterError.onError = reported.add;
    Object? unreached;

    try {
      final captureTheme = themeName(brightness);
      final storedTheme = switch (screen.storedTheme) {
        StoredTheme.same => captureTheme,
        StoredTheme.other => captureTheme == 'dark' ? 'light' : 'dark',
      };
      final preferences = ScreenshotPreferences(
        theme: storedTheme,
        language: screen.language,
        writeFails: screen.writeFails,
      );
      await tester.pumpWidget(chimeraApp(screen, preferences));
      await tester.pumpAndSettle();

      if (screen.page case final page?) {
        // A page only a fake service reaches, in the theme the app resolved.
        final theme = resolvedTheme(tester);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            home: page(screen.language),
          ),
        );
        await tester.pumpAndSettle();
      }

      final context = Shot(brightness: brightness, localeTag: screen.language);
      for (final step in screen.steps) {
        await step.run(tester, context);
      }
      if (!screen.keepScroll) await scrollToTop(tester, screen);
      await revealIn(tester, screen);
      expectState(screen, screen.language);
      // At twice the text size the state is scrolled into view; the main
      // windows keep the page from its top, and only say when it is not.
      if (small) await revealNaming(tester, screen);
      final naming = namingWidget(screen, screen.language);
      final element = naming.finder.evaluate().first;
      if (!isInWindow(tester, element)) {
        final where = windowRect(element);
        recordOffscreen(
          shot,
          '${naming.name} is outside the window '
          '(${where.left.round()}, ${where.top.round()}, '
          '${where.width.round()} x ${where.height.round()}; the window is '
          '${size.width.round()} x ${size.height.round()})',
        );
        if (small) {
          throw StateError(
            '${screen.name}: ${naming.name} is not in the small window.',
          );
        }
      }
      await capture(tester, folder, shot, brightness);
    } on Object catch (error) {
      unreached = error;
    } finally {
      FlutterError.onError = handler;
    }

    // Described while the tree they name is still there.
    recordOverflows(shot, [
      for (final details in reported)
        if (isOverflow(details)) details,
    ]);
    for (final details in reported) {
      if (!isOverflow(details)) {
        faults.add(describeFault(details.exception, details: details));
      }
    }
    // What was thrown outside a frame (an unawaited future of the app).
    for (
      Object? pending = tester.takeException();
      pending != null;
      pending = tester.takeException()
    ) {
      faults.add(describeFault(pending));
    }
    recordExceptions(shot, faults);

    // The tree goes before the test ends, and with it what the states keep
    // (an open dialog, a request that never answers).
    await tester.pumpWidget(const SizedBox.shrink());

    if (unreached != null) {
      // A picture of a state that was not reached is not left to be
      // mistaken for it.
      discardCapture(folder, shot);
      fail('$shot: $unreached');
    }
  });
}
