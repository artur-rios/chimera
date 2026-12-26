import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Which set of screenshots a run writes: `--dart-define=SHOTS=<set>`, and
/// `after` when the flag is absent.
const String screenshotSet = String.fromEnvironment(
  'SHOTS',
  defaultValue: 'after',
);

/// The name a theme goes by in a capture's file and in a recorded fault.
String themeName(Brightness brightness) =>
    brightness == Brightness.dark ? 'dark' : 'light';

/// The name a capture's file and its faults go by:
/// `<state>_<theme>_<width>`, and `<state>_<theme>_320x2` for the small set
/// (320 px wide, text at twice its size).
String captureName(String state, Brightness brightness, String window) =>
    '${state}_${themeName(brightness)}_$window';

// --- Fonts ------------------------------------------------------------------

/// The families of the application's `FontManifest.json` a capture is drawn
/// with: the Material icons and Bifrost's two families, which its theme names
/// in full (`packages/bifrost_ui/Geist`), as the manifest does. `Noto Color
/// Emoji` (4.9 MB of COLRv1 glyphs) is left out on purpose: no state types an
/// emoji, and the test engine is not known to draw it. (Bifrost's
/// `loadBifrostFonts` would load every family of the manifest, the emoji
/// font included.)
const List<String> _manifestFamilies = <String>[
  'MaterialIcons',
  'packages/bifrost_ui/Geist',
  'packages/bifrost_ui/JetBrains Mono',
];

Future<void>? _fontsLoading;

/// What a run's text and icons are drawn with, said at the end of the run so
/// a capture is never read as drawn in a font the application does not ship.
final List<String> fontsUsed = <String>[];

/// Loads the fonts a capture is drawn with, so text is drawn with letters and
/// icons with glyphs instead of the test engine's boxes: the Material icons
/// and Bifrost's Geist and JetBrains Mono from the application's
/// `FontManifest.json`, and Roboto from the Flutter SDK's cache, the family
/// Material's text styles name when a theme names none (what the "before"
/// set was drawn with).
///
/// The test engine answers a family it does not know with its own box font,
/// so a family the application names and this does not load is drawn as
/// boxes: a family the application starts to name is added here.
///
/// The one place the fonts are chosen. Call it once, before the first frame;
/// calling it again does nothing more.
Future<void> loadScreenshotFonts() => _fontsLoading ??= _loadFonts();

Future<void> _loadFonts() async {
  final manifest = (json.decode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<Object?>).cast<Map<String, Object?>>();
  for (final family in _manifestFamilies) {
    final entries = manifest.where((entry) => entry['family'] == family);
    if (entries.isEmpty) {
      throw StateError(
        'The font family $family is not in the FontManifest.json: is '
        '`uses-material-design: true` still in pubspec.yaml?',
      );
    }
    final loader = FontLoader(family);
    for (final font in entries.single['fonts']! as List<Object?>) {
      final asset = (font! as Map<String, Object?>)['asset']! as String;
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
    fontsUsed.add('$family (the application bundle)');
  }

  await _loadRoboto();
  fontsUsed.add('Roboto (the Flutter SDK cache)');
}

Future<void> _loadRoboto() async {
  final root =
      Platform.environment['FLUTTER_ROOT'] ??
      '${Platform.environment['HOME']}/sdk/flutter';
  final directory = '$root/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');

  for (final style in <String>[
    'Regular',
    'Italic',
    'Medium',
    'MediumItalic',
    'Bold',
    'BoldItalic',
  ]) {
    final file = File('$directory/Roboto-$style.ttf');
    if (!file.existsSync()) {
      throw StateError('The font ${file.path} is missing.');
    }
    roboto.addFont(
      Future<ByteData>.value(ByteData.sublistView(file.readAsBytesSync())),
    );
  }

  await roboto.load();
}

// --- Captures ---------------------------------------------------------------

/// Fails at once unless the run started where the application's
/// `pubspec.yaml` is: the captures and the lists of faults are written to
/// `build/screenshots/`, relative to the directory the run started in, and
/// the fixtures are read from the repository's `tests/fixtures/`.
void requireApplicationRoot() {
  final pubspec = File('pubspec.yaml');
  if (!pubspec.existsSync() ||
      !pubspec.readAsStringSync().contains(
        RegExp(r'^name: chimera_gui$', multiLine: true),
      ) ||
      !File('tool/screenshots/capture_test.dart').existsSync()) {
    throw StateError(
      'Run the screenshot harness from apps/chimera_gui (where its '
      'pubspec.yaml is), not from ${Directory.current.path}: '
      'flutter test tool/screenshots/capture_test.dart --dart-define=SHOTS=<set>',
    );
  }
}

File _captureFile(String folder, String name) =>
    File('build/screenshots/$screenshotSet/$folder$name.png');

/// Deletes the file the capture [name] would be written to under [folder]
/// (`''` or `'small/'`), so that a capture that fails leaves no image of an
/// earlier run behind it.
void discardCapture(String folder, String name) {
  final file = _captureFile(folder, name);
  if (file.existsSync()) file.deleteSync();
}

/// Gives what is decoded outside the test's fake clock (an image, a QR code's
/// PNG) the real time it needs, then draws what it brought. `pumpAndSettle`
/// does not wait for it.
Future<void> settleImages(WidgetTester tester, {int rounds = 3}) async {
  for (var round = 0; round < rounds; round++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
  }
}

/// Whether [element] is drawn in the window as it stands: laid out, inside
/// the window and inside every clip above it (a scrolled page's viewport, a
/// dialog's shape), and under no opacity of nought. A widget that fits in
/// the window must be shown whole; one larger than the window, at least its
/// middle. A widget built below the fold, ready to scroll in, or cut by the
/// window's edge, is not drawn.
bool isInWindow(WidgetTester tester, Element element) {
  final object = element.renderObject;
  if (object is! RenderBox || !object.attached || !object.hasSize) {
    return false;
  }
  // Global coordinates are the window's physical pixels (the ratio is 1).
  var shown = Offset.zero & tester.view.physicalSize;
  RenderObject child = object;
  for (var parent = child.parent; parent != null; parent = parent.parent) {
    if (parent is RenderOpacity && parent.opacity == 0) return false;
    if (parent is RenderAnimatedOpacity && parent.opacity.value == 0) {
      return false;
    }
    if (parent.describeApproximatePaintClip(child) case final clip?) {
      shown = shown.intersect(
        MatrixUtils.transformRect(parent.getTransformTo(null), clip),
      );
    }
    child = parent;
  }
  final box = MatrixUtils.transformRect(
    object.getTransformTo(null),
    Offset.zero & object.size,
  );
  final window = tester.view.physicalSize;
  if (box.width <= window.width && box.height <= window.height) {
    // Half a pixel of slack for edges that fall between pixels.
    final within = shown.inflate(0.5);
    return within.contains(box.topLeft) &&
        within.contains(box.bottomRight - const Offset(0.01, 0.01));
  }
  return shown.contains(box.center);
}

/// Where [element] is drawn, in the window's coordinates, for a record.
Rect windowRect(Element element) {
  final object = element.renderObject;
  if (object is! RenderBox || !object.attached || !object.hasSize) {
    return Rect.zero;
  }
  return MatrixUtils.transformRect(
    object.getTransformTo(null),
    Offset.zero & object.size,
  );
}

/// The element at the end of the tree's first-child chain: under the app's
/// Theme whatever the widgets in between are.
Element _leaf(WidgetTester tester) {
  Element leaf = tester.binding.rootElement!;
  var more = true;
  while (more) {
    more = false;
    leaf.visitChildren((child) {
      if (!more) {
        leaf = child;
        more = true;
      }
    });
  }
  return leaf;
}

/// The theme the app resolved for itself, read under its `MaterialApp`.
ThemeData resolvedTheme(WidgetTester tester) => Theme.of(_leaf(tester));

/// Writes what the pumped window shows to
/// `build/screenshots/<set>/<folder><name>.png`, at one pixel per logical
/// pixel. Fails unless the app resolved the [brightness] asked for: the
/// capture would be written under the wrong name.
Future<void> capture(
  WidgetTester tester,
  String folder,
  String name,
  Brightness brightness,
) async {
  final images = find.byType(Image).evaluate().isNotEmpty;
  await settleImages(tester, rounds: images ? 20 : 3);

  final resolved = resolvedTheme(tester).brightness;
  if (resolved != brightness) {
    throw StateError(
      'The capture "$name" asked for the ${themeName(brightness)} theme (the '
      "stored preference and the platform's brightness), but the app's tree "
      'resolved the ${themeName(resolved)} one.',
    );
  }
  final view = tester.view;
  final size = view.physicalSize / view.devicePixelRatio;
  final file = _captureFile(folder, name);
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;

  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size, pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();

    if (bytes == null) {
      throw StateError('Encoding ${file.path} as a PNG gave no bytes.');
    }
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes.buffer.asUint8List());
  });
}

// --- Faults -----------------------------------------------------------------
//
// A third list, `offscreen.txt`, is not a fault of the application but of a
// capture: the widget that names its state (see `namingWidget` in
// `screens.dart`) is not in the window, so the picture does not show the
// state its name says. One line per capture; recorded for the three main
// windows, where a page is drawn from its top, and fatal for the small
// window, where the harness scrolls the state into view.
//
// Two lists, kept apart, and neither fails the run: they are faults of the
// application, which the "before" set exists to show. A layout overflow is
// drawn in the capture with its stripes and listed in `overflows.txt`;
// anything else the application reports or throws while a state is reached
// and drawn is listed in `exceptions.txt`, and the picture is still written.
// Each list has one line per capture (state, theme and window), with every
// distinct fault it had. Neither file exists unless something was listed in
// it. What does fail a capture, and leaves no picture, is a state that could
// not be reached: a finder that finds nothing (see `screens.dart`).

File _faultFile(String name) => File('build/screenshots/$screenshotSet/$name');

final File _exceptionsFile = _faultFile('exceptions.txt');
final File _overflowsFile = _faultFile('overflows.txt');
final File _offscreenFile = _faultFile('offscreen.txt');

int _exceptions = 0;
int _overflows = 0;
int _offscreen = 0;

/// Deletes the set's `exceptions.txt`, `overflows.txt` and `offscreen.txt`,
/// so an old run's
/// are never mistaken for this one's. Call it at the start of a run.
void clearRecordedFaults() {
  _exceptions = 0;
  _overflows = 0;
  _offscreen = 0;
  for (final file in <File>[_exceptionsFile, _overflowsFile, _offscreenFile]) {
    if (file.existsSync()) file.deleteSync();
  }
}

void _append(File file, String line) {
  file.parent.createSync(recursive: true);
  file.writeAsStringSync('$line\n', mode: FileMode.append);
}

/// Whether [details] is a layout overflow: the report a render object makes
/// when it is laid out larger than the room it was given ("A RenderFlex
/// overflowed by 98 pixels on the right."), and nothing else that happens to
/// use the word.
bool isOverflow(FlutterErrorDetails details) {
  final exception = details.exception;
  return exception is FlutterError &&
      RegExp(r'^A Render\w+ overflowed by ').hasMatch(exception.message);
}

/// The first line of [error] and, for an error the framework reports, the
/// widget that caused it, with the package and file it was created in when
/// the report says.
String describeFault(Object error, {FlutterErrorDetails? details}) {
  final lines = (details?.toString() ?? error.toString()).split('\n');
  final first = (details?.exceptionAsString() ?? error.toString())
      .split('\n')
      .first;
  final buffer = StringBuffer(first);
  final marker = lines.indexWhere(
    (line) => line.contains('error-causing widget was'),
  );

  if (marker >= 0 && marker + 1 < lines.length) {
    buffer.write(' | ${lines[marker + 1].trim()}');
    final created = lines
        .skip(marker + 1)
        .take(3)
        .map(
          (line) =>
              RegExp(r'[\w.-]+/lib/\S+:\d+:\d+').firstMatch(line)?.group(0),
        )
        .nonNulls;
    if (created.isNotEmpty) buffer.write(' at ${created.first}');
  }
  return buffer.toString();
}

/// Lists the distinct layout overflows of the capture [capture] in
/// `overflows.txt`, on one line.
void recordOverflows(String capture, List<FlutterErrorDetails> overflows) {
  if (overflows.isEmpty) return;
  final described = <String>{
    for (final details in overflows)
      describeFault(details.exception, details: details),
  };
  _append(_overflowsFile, '$capture: ${described.join(' ;; ')}');
  _overflows++;
}

/// Lists the distinct faults of the capture [capture] in `exceptions.txt`,
/// on one line.
void recordExceptions(String capture, List<String> faults) {
  if (faults.isEmpty) return;
  _append(_exceptionsFile, '$capture: ${faults.toSet().join(' ;; ')}');
  _exceptions++;
}

/// Lists in `offscreen.txt` that the capture [capture] does not show what
/// names its state ([description]).
void recordOffscreen(String capture, String description) {
  _append(_offscreenFile, '$capture: $description');
  _offscreen++;
}

/// Says, at the end of a run, which fonts drew it, how many captures
/// overflowed or threw, and where each list is.
void reportRecordedFaults() {
  // ignore: avoid_print
  print('--- drawn with ${fontsUsed.join('; ')}');
  if (_overflows > 0) {
    // ignore: avoid_print
    print(
      '--- $_overflows capture(s) with a layout overflow, drawn in their '
      'captures: ${_overflowsFile.absolute.path}',
    );
  }
  if (_offscreen > 0) {
    // ignore: avoid_print
    print(
      '--- $_offscreen capture(s) not showing what names their state: '
      '${_offscreenFile.absolute.path}',
    );
  }
  if (_exceptions > 0) {
    // ignore: avoid_print
    print(
      '--- $_exceptions capture(s) with an exception, still drawn: '
      '${_exceptionsFile.absolute.path}',
    );
  }
}
