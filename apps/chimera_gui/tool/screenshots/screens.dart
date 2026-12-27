// The states the screenshot harness draws, and how each is reached.
//
// Every state is the real `ChimeraApp`, opened at an address with
// `initialLocation`, and brought to its state the way a person brings it
// there: text typed into the fields, buttons tapped, options chosen, through
// the widgets' Keys. The services are the real pure-Dart ones, except where a
// state would draw something different every run (the generators: seeded or
// fixed through their `forTesting` constructors) or would need the machine
// (the native pages' processes: fakes, pumped on the page directly with its
// `service`/`supported` overrides, in the theme the app resolved). Files
// "picked" are the repository's fixtures, and the clock is `fixedNow`. Nothing
// reaches the network, the clipboard, the file system beyond the fixtures, or
// a process.
//
// Each state says what makes it that state (`shows`, `showsText`, `hides`):
// a capture whose state is not on screen fails, and leaves no picture.
//
// The generators' `forTesting` constructors are how the package's own tests
// draw the same values every run; this harness is a test in all but its
// folder, which keeps it out of the suites.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/app.dart';
import 'package:chimera_gui/dotnet_build_page.dart';
import 'package:chimera_gui/dotnet_bump_page.dart';
import 'package:chimera_gui/dotnet_clean_page.dart';
import 'package:chimera_gui/dotnet_test_page.dart';
import 'package:chimera_gui/minimal_library_page.dart';
import 'package:chimera_gui/update_page.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:chimera_platform/chimera_platform.dart';
import 'package:chimera_utilities/chimera_utilities.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'screenshot_support.dart';

/// The moment every state is drawn at: what the cron page counts from.
final DateTime fixedNow = DateTime.utc(2026, 12, 26, 9, 30);

const MessageCatalog _catalog = MessageCatalog();

/// How the stored theme preference starts, relative to the capture's theme.
enum StoredTheme {
  /// The capture's own: `dark` for a dark capture, `light` for a light one.
  same,

  /// The other one, for a state that switches to the capture's theme.
  other,
}

/// One state of the set: where it is, what is stored, what the person does,
/// and what shows it was reached.
final class Screen {
  const Screen(
    this.name, {
    this.at = '/',
    this.page,
    this.steps = const <Step>[],
    this.shows = const <String>[],
    this.showsText = const <String>[],
    this.hides = const <String>[],
    this.disabled = const <String>[],
    this.reveal,
    this.revealAlignment = 0,
    this.revealEnd = false,
    this.keepScroll = false,
    this.settles = true,
    this.small = false,
    this.language = 'en',
    this.storedTheme = StoredTheme.same,
    this.writeFails = false,
    this.updateChecker,
  });

  /// The capture's name, as its files name it: the page, then the state.
  final String name;

  /// The address the app opens at.
  final String at;

  /// A page pumped directly, for the states only a fake native service
  /// reaches, given the locale. It is drawn in the theme the app resolved,
  /// borrowed from a `ChimeraApp` pumped first.
  final Widget Function(String localeTag)? page;

  /// What the person does, in order, once the state's address is drawn.
  final List<Step> steps;

  /// Keys that must be in the tree for the state to be this one.
  final List<String> shows;

  /// Texts that must be in the tree for the state to be this one.
  final List<String> showsText;

  /// Keys that must not be in the tree for the state to be this one.
  final List<String> hides;

  /// Keys of buttons that must be there and disabled (work in progress).
  final List<String> disabled;

  /// A key brought into view before the shot, for a state that is a place
  /// further down a page (a scrolled state). Every other state is drawn as
  /// the window shows it from the top of its page.
  final String? reveal;

  /// Where [reveal] is put in its viewport: 0 at the top, 1 at the bottom.
  final double revealAlignment;

  /// Whether the page is scrolled to its end before the shot, for a state at
  /// the foot of a page whose lowest key depends on the width (home's two
  /// panels: side by side, the appearance selector is the lower one;
  /// stacked, the language selector).
  final bool revealEnd;

  /// Whether the page is drawn where the steps left it, for a state with an
  /// overlay positioned against it (an open menu).
  final bool keepScroll;

  /// Whether the state comes to rest. One showing work in progress animates
  /// for as long as it is shown, and is drawn after a fixed time instead.
  final bool settles;

  /// Whether the state is also drawn at 320 x 568 with text at twice its
  /// size.
  final bool small;

  /// The stored language preference.
  final String language;

  /// The stored theme preference.
  final StoredTheme storedTheme;

  /// Whether storing a preference fails.
  final bool writeFails;

  /// What checks for updates; with one, the app offers update checks (on
  /// native builds only).
  final UpdateCheckCallback? updateChecker;
}

/// What a step knows of the capture it is drawn for.
final class Shot {
  const Shot({required this.brightness, required this.localeTag});

  final Brightness brightness;
  final String localeTag;
}

// --- Steps ------------------------------------------------------------------

/// One thing the person does. A step whose widget is not there fails the
/// capture: the state could not be reached.
sealed class Step {
  const Step();

  Future<void> run(WidgetTester tester, Shot shot);
}

Finder _key(String key) => find.byKey(Key(key));

Future<void> _show(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

/// Types [text] into the field of [key], replacing what it held.
final class Enter extends Step {
  const Enter(this.key, this.text);

  final String key;
  final String text;

  @override
  Future<void> run(WidgetTester tester, Shot shot) async {
    await _show(tester, _key(key));
    await tester.enterText(_key(key), text);
    await tester.pumpAndSettle();
  }
}

/// Taps the widget of [key]. With [settles] false, for work that shows
/// progress for as long as it runs, the screen is drawn on for [wait] instead
/// of until it comes to rest.
final class Tap extends Step {
  const Tap(this.key, {this.settles = true, this.wait = Duration.zero});

  final String key;
  final bool settles;
  final Duration wait;

  @override
  Future<void> run(WidgetTester tester, Shot shot) async {
    await _show(tester, _key(key));
    await tester.tap(_key(key));
    if (settles) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(wait);
    }
  }
}

/// Opens the dropdown of [key] and, unless [label] is null, picks the item
/// whose text is the catalog's [label] (or [label] itself when the catalog
/// has no such key).
final class Choose extends Step {
  const Choose(this.key, this.label);

  final String key;
  final String? label;

  @override
  Future<void> run(WidgetTester tester, Shot shot) async {
    await _show(tester, _key(key));
    await tester.tap(_key(key));
    await tester.pumpAndSettle();
    final label = this.label;
    if (label == null) return;
    await tester.tap(find.text(_text(shot.localeTag, label)).last);
    await tester.pumpAndSettle();
  }
}

/// Taps the segment of the theme selector that is the capture's theme.
final class ChooseCaptureTheme extends Step {
  const ChooseCaptureTheme();

  @override
  Future<void> run(WidgetTester tester, Shot shot) async {
    final selector = _key('theme-selector');
    await _show(tester, selector);
    final label = _catalog.lookup(
      shot.localeTag,
      shot.brightness == Brightness.dark ? 'theme.dark' : 'theme.light',
    );
    await tester.tap(find.descendant(of: selector, matching: find.text(label)));
    await tester.pumpAndSettle();
  }
}

/// Lets what the page decodes outside the test's clock (an image) finish,
/// until the widget of [key] is there or [rounds] have passed.
final class AwaitDecoded extends Step {
  const AwaitDecoded(this.key, {this.rounds = 60});

  final String key;
  final int rounds;

  @override
  Future<void> run(WidgetTester tester, Shot shot) async {
    for (var round = 0; round < rounds; round++) {
      if (_key(key).evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }
}

/// The catalog's text for [key] in [localeTag], or [key] itself when the
/// catalog has none.
String _text(String localeTag, String key) {
  try {
    return _catalog.lookup(localeTag, key);
  } on ArgumentError {
    return key;
  }
}

/// Brings [screen.reveal] into view, aligned as the screen asks.
Future<void> revealIn(WidgetTester tester, Screen screen) async {
  if (screen.revealEnd) {
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(position.maxScrollExtent);
    await _rest(tester, screen);
    return;
  }
  final key = screen.reveal;
  if (key == null) return;
  final target = _key(key);
  if (target.evaluate().isEmpty) {
    throw StateError('${screen.name}: nothing to reveal with the key $key.');
  }
  await Scrollable.ensureVisible(
    tester.element(target.first),
    alignment: screen.revealAlignment,
  );
  await _rest(tester, screen);
}

/// What names [screen]'s state, the first of what it asserts: its first
/// key, else its first text, else its first disabled button.
({String name, Finder finder}) namingWidget(Screen screen, String localeTag) {
  if (screen.shows.isNotEmpty) {
    final key = screen.shows.first;
    return (name: 'the key $key', finder: _key(key));
  }
  if (screen.showsText.isNotEmpty) {
    final text = _text(localeTag, screen.showsText.first);
    return (
      name: 'the text "$text"',
      finder: find.textContaining(text, findRichText: true),
    );
  }
  if (screen.disabled.isNotEmpty) {
    final key = screen.disabled.first;
    return (name: 'the key $key', finder: _key(key));
  }
  throw StateError('${screen.name} asserts nothing that names it.');
}

/// Scrolls the page, as a person would, until the widget that names
/// [screen]'s state has its middle in the window's middle, when it is not
/// shown in the window already (see `isInWindow`). For the small window, where text at twice its
/// size pushes a result or a failure below the fold.
Future<void> revealNaming(WidgetTester tester, Screen screen) async {
  final naming = namingWidget(screen, screen.language).finder;
  final elements = naming.evaluate();
  if (elements.isEmpty || isInWindow(tester, elements.first)) return;
  await Scrollable.ensureVisible(elements.first, alignment: 0.5);
  await _rest(tester, screen);
}

Future<void> _rest(WidgetTester tester, Screen screen) async {
  if (screen.settles) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Puts every vertical scrollable back at its start, so the window shows
/// the page as it opens.
Future<void> scrollToTop(WidgetTester tester, Screen screen) async {
  for (final element in find.byType(Scrollable).evaluate()) {
    final state = (element as StatefulElement).state as ScrollableState;
    final position = state.position;
    if (position.axis == Axis.vertical &&
        position.hasPixels &&
        position.pixels != position.minScrollExtent) {
      position.jumpTo(position.minScrollExtent);
    }
  }
  await _rest(tester, screen);
}

/// Fails unless [screen]'s state is the one on screen.
void expectState(Screen screen, String localeTag) {
  final missing = <String>[
    for (final key in screen.shows)
      if (_key(key).evaluate().isEmpty) 'the key $key',
    for (final text in screen.showsText)
      if (find
          .textContaining(_text(localeTag, text), findRichText: true)
          .evaluate()
          .isEmpty)
        'the text "${_text(localeTag, text)}"',
  ];
  final unexpected = <String>[
    for (final key in screen.hides)
      if (_key(key).evaluate().isNotEmpty) 'the key $key',
    for (final key in screen.disabled)
      if (!_isDisabledButton(key)) 'the key $key, not a disabled button',
  ];
  final problems = <String>[
    if (missing.isNotEmpty) 'missing ${missing.join(', ')}',
    if (unexpected.isNotEmpty) 'showing ${unexpected.join(', ')}',
  ];
  if (problems.isNotEmpty) {
    throw StateError('${screen.name} was not reached: ${problems.join('; ')}.');
  }
}

bool _isDisabledButton(String key) {
  final widgets = _key(key).evaluate().map((element) => element.widget);
  return widgets.isNotEmpty &&
      widgets.every((widget) => widget is ButtonStyleButton && !widget.enabled);
}

// --- Fixtures ---------------------------------------------------------------

/// What the fixtures read and build once, before the first capture.
final class Fixtures {
  Fixtures._({
    required this.certificatePem,
    required this.gzip,
    required this.qrPng,
  });

  /// The repository's test certificate, PEM.
  final String certificatePem;

  /// A GZIP member of JSON text (`tests/fixtures/encoded/gzip`).
  final List<int> gzip;

  /// A QR code of [qrText], drawn by the real encoder.
  final List<int> qrPng;

  static Fixtures? _loaded;

  /// The fixtures, once [load] has run.
  static Fixtures get loaded =>
      _loaded ?? (throw StateError('Fixtures.load has not run.'));

  /// Reads the fixtures from `../../tests/fixtures` and draws the QR code.
  static Future<void> load() async {
    String read(String path) =>
        File('../../tests/fixtures/$path').readAsStringSync();
    final hex = read('encoded/gzip/compressible.gzip.hex').trim();
    final qr = await const QrEncodeService().execute(
      const QrEncodeOperationRequest(text: qrText, size: 256),
    );
    _loaded = Fixtures._(
      certificatePem: read('certificates/certificate.pem'),
      gzip: <int>[
        for (var index = 0; index + 1 < hex.length; index += 2)
          int.parse(hex.substring(index, index + 2), radix: 16),
      ],
      qrPng: switch (qr) {
        ChimeraSuccess<QrEncodeOutput>(:final value) => value.pngBytes,
        _ => throw StateError('The QR fixture could not be drawn.'),
      },
    );
  }
}

/// The text the QR fixture holds.
const String qrText = 'https://chimera.example/tools?from=qr';

/// A preference store that answers what the capture stores, and fails
/// writes when asked to.
final class ScreenshotPreferences implements PreferenceGateway {
  ScreenshotPreferences({
    required String theme,
    required String language,
    this.writeFails = false,
  }) : _stored = <PreferenceKey, String>{
         PreferenceKey.theme: theme,
         PreferenceKey.language: language,
       };

  final Map<PreferenceKey, String> _stored;
  final bool writeFails;

  @override
  Future<ChimeraResult<String?>> read(PreferenceKey key) async =>
      ChimeraSuccess<String?>(_stored[key]);

  @override
  Future<ChimeraResult<void>> write(PreferenceKey key, String value) async {
    if (writeFails) {
      return const ChimeraFailure<void>(
        kind: FailureKind.access,
        code: 'write_failed',
        messageKey: 'error.preference.access',
      );
    }
    _stored[key] = value;
    return const ChimeraSuccess<void>(null);
  }
}

/// The same numbers every run: what the generators draw from.
int Function(int) _seededInts() {
  final random = Random(20261226);
  return random.nextInt;
}

List<int> Function() _seededBytes() {
  final random = Random(20261226);
  return () => List<int>.generate(16, (_) => random.nextInt(256));
}

final SyntheticPerson _person = SyntheticPerson(
  locale: PersonLocale.us,
  givenName: 'Avery',
  familyName: 'Reed',
  birthDate: DateTime.utc(1990, 6, 15),
  address: const PersonAddress(
    street: '100 Example Avenue',
    city: 'San Francisco',
    region: 'CA',
    postalCode: '94105',
    countryCode: 'US',
  ),
  phone: '+1 (415) 555-0100',
  email: 'avery.reed01@example.com',
  identifiers: const [
    PersonIdentifier(
      locale: PersonLocale.us,
      type: IdentityDocumentType.ssn,
      value: '219-09-9999',
    ),
  ],
);

/// The real `ChimeraApp`, with fixtures for everything a state taps.
Widget chimeraApp(Screen screen, PreferenceGateway preferences) {
  final fixtures = Fixtures.loaded;
  final updateChecker = screen.updateChecker;
  return ChimeraApp(
    preferenceGateway: preferences,
    initialLocation: screen.at,
    currentTime: () => fixedNow,
    passwordService: PasswordService(
      generator: PasswordGenerator.forTesting(randomInt: _seededInts()),
    ),
    uuidService: UuidService(
      generator: UuidGenerator.forTesting(
        randomBytes: _seededBytes(),
        nowMilliseconds: () => fixedNow.millisecondsSinceEpoch,
      ),
    ),
    cardService: CardService(
      generator: CardGenerator.forTesting(candidate: (_) => '4242424242424242'),
    ),
    identityDocumentService: IdentityDocumentService(
      generator: IdentityDocumentGenerator.forTesting(
        candidate: (_, _, _) => '219099999',
      ),
    ),
    personService: PersonService(
      generator: PersonGenerator.forTesting(
        candidate: (_, _) => _person,
        today: () => fixedNow,
      ),
    ),
    base64EncodeFilePicker: () async =>
        utf8.encode('Chimera reads this file from a fixture.\n'),
    gzipDecompressFilePicker: () async => List<int>.of(fixtures.gzip),
    qrDecodeFilePicker: () async => List<int>.of(fixtures.qrPng),
    // A file that cannot be read: what the list comparison reports.
    listCompareLeftFilePicker: () async =>
        throw const FileSystemException('Permission denied', '/work/left.txt'),
    // Not UTF-8: what makes the URL encoder refuse a file.
    urlEncodeFilePicker: () async => <int>[0xC3, 0x28, 0xA0, 0xA1],
    updateChecksEnabled: updateChecker != null,
    updateChecker: updateChecker,
    updateApplier: updateChecker == null ? null : _neverApplied,
  );
}

Future<ChimeraResult<UpdateApplyResult>> _neverApplied(
  ReleaseMetadata release,
) => Completer<ChimeraResult<UpdateApplyResult>>().future;

ReleaseMetadata _release(String version) => ReleaseMetadata(
  releaseVersion: SemanticVersion.parse(version),
  platform: ReleasePlatform.linux,
  application: ReleaseApplication.desktop,
  packageType: ReleasePackageType.portable,
  downloadUrl: Uri.parse(
    'https://example.invalid/chimera/v$version/chimera-desktop-linux-x64.tar.gz',
  ),
  checksum: '3f' * 32,
);

Future<ChimeraResult<UpdateCheckResult>> _updateAvailable() async =>
    ChimeraSuccess<UpdateCheckResult>(
      UpdateCheckResult.available(
        SemanticVersion.parse('0.1.3'),
        _release('0.2.0'),
      ),
    );

Future<ChimeraResult<UpdateCheckResult>> _updateNeverAnswers() =>
    Completer<ChimeraResult<UpdateCheckResult>>().future;

// --- Native pages, pumped directly ------------------------------------------

Future<ChimeraResult<DotnetBuildOutput>> _buildNeverEnds(
  DotnetBuildRequest request, {
  OperationCancellation? cancellation,
  void Function(String)? onDiagnostic,
}) {
  onDiagnostic?.call(
    '  Determining projects to restore...\n'
    '  Restored /work/src/Chimera.Sample/Chimera.Sample.csproj.\n',
  );
  return Completer<ChimeraResult<DotnetBuildOutput>>().future;
}

Future<ChimeraResult<DotnetBuildOutput>> _buildFails(
  DotnetBuildRequest request, {
  OperationCancellation? cancellation,
  void Function(String)? onDiagnostic,
}) async {
  onDiagnostic?.call(
    '/work/src/Chimera.Sample/Program.cs(12,9): error CS0103: The name '
    "'Consol' does not exist in the current context\n"
    'Build FAILED.\n',
  );
  return const ChimeraFailure<DotnetBuildOutput>(
    kind: FailureKind.processing,
    code: 'dotnet.command-failed',
    messageKey: 'error.dotnet.commandFailed',
    details: <String, Object?>{'exitCode': 1},
  );
}

Widget _dotnetBuildRunning(String localeTag) => DotnetBuildPage(
  catalog: _catalog,
  localeTag: localeTag,
  builder: _buildNeverEnds,
  supported: true,
);

Widget _dotnetBuildFailing(String localeTag) => DotnetBuildPage(
  catalog: _catalog,
  localeTag: localeTag,
  builder: _buildFails,
  supported: true,
);

Widget _dotnetBuildUnsupported(String localeTag) =>
    DotnetBuildPage(catalog: _catalog, localeTag: localeTag, supported: false);

/// A finished test run: one test failed, its console output streamed, the
/// results and the coverage report kept at their paths.
Future<ChimeraResult<DotnetTestOutput>> _testFails(
  DotnetTestRequest request, {
  OperationCancellation? cancellation,
  void Function(String)? onDiagnostic,
}) async {
  onDiagnostic?.call(
    '  Failed Chimera.Sample.Tests.ProgramTests.GivenAName_WhenGreeted_'
    'ThenItIsGreeted [12 ms]\n'
    '  Error Message:\n'
    '   Assert.Equal() Failure: Strings differ\n'
    'Failed!  - Failed: 1, Passed: 41, Skipped: 0, Total: 42\n',
  );
  return const ChimeraFailure<DotnetTestOutput>(
    kind: FailureKind.processing,
    code: 'dotnet.test-failed',
    messageKey: 'error.dotnet.testFailed',
    details: <String, Object?>{
      'exitCode': 1,
      'resultsDirectory': '/work/tests/TestResults',
      'reportDirectory': '/work/docs/coverage-report',
    },
  );
}

Widget _dotnetTestFailing(String localeTag) => DotnetTestPage(
  catalog: _catalog,
  localeTag: localeTag,
  tester: _testFails,
  supported: true,
);

Widget _dotnetTestUnsupported(String localeTag) =>
    DotnetTestPage(catalog: _catalog, localeTag: localeTag, supported: false);

final class _CleanGateway implements DotnetCleanGateway {
  @override
  Future<String> resolveRoot(String? root) async => root ?? '/work/src';

  @override
  Future<List<String>> discover(String root) async => <String>[
    '$root/Chimera.Sample/bin',
    '$root/Chimera.Sample/obj',
    '$root/Chimera.Sample.Tests/bin',
    '$root/Chimera.Sample.Tests/obj',
  ];

  @override
  Future<void> validateRoot(String root) async {}

  @override
  Future<void> deleteArtifact(String root, String path) async {}
}

Widget _dotnetCleanFake(String localeTag) => DotnetCleanPage(
  catalog: _catalog,
  localeTag: localeTag,
  service: DotnetCleanService(_CleanGateway()),
);

Widget _dotnetCleanUnsupported(String localeTag) =>
    DotnetCleanPage(catalog: _catalog, localeTag: localeTag, supported: false);

final class _BumpNeverEnds
    implements OperationService<DotnetBumpRequest, DotnetBumpOutput> {
  const _BumpNeverEnds();

  @override
  Future<ChimeraResult<DotnetBumpOutput>> execute(DotnetBumpRequest request) =>
      Completer<ChimeraResult<DotnetBumpOutput>>().future;
}

Widget _dotnetBumpRunning(String localeTag) => DotnetBumpPage(
  catalog: _catalog,
  localeTag: localeTag,
  service: const _BumpNeverEnds(),
);

Widget _dotnetBumpUnsupported(String localeTag) =>
    DotnetBumpPage(catalog: _catalog, localeTag: localeTag, supported: false);

Widget _minimalLibraryUnsupported(String localeTag) =>
    MinimalLibraryPage(localeTag: localeTag, supported: false);

// --- Inputs -----------------------------------------------------------------

const String _longEncodedQuery =
    'name%3DAda%20Lovelace%26role%3Dmathematician%26note%3DThe%20Analytical'
    '%20Engine%20weaves%20algebraic%20patterns%20just%20as%20the%20Jacquard'
    '%20loom%20weaves%20flowers%20and%20leaves%26';

const String _wideJsonArray =
    '[{"id":1,"name":"Ada Lovelace","email":"ada@example.com",'
    '"role":"Mathematician","city":"London","country":"United Kingdom",'
    '"joined":"1843-07-01","active":true},'
    '{"id":2,"name":"Grace Hopper","email":"grace@example.com",'
    '"role":"Rear admiral","city":"Arlington","country":"United States",'
    '"joined":"1944-07-02","active":true},'
    '{"id":3,"name":"Alan Turing","email":"alan@example.com",'
    '"role":"Logician","city":"Wilmslow","country":"United Kingdom",'
    '"joined":"1936-05-28","active":false}]';

const String _jwtSecret = 'chimera-screenshot-secret-of-32-bytes!';

// The well-known HS256 example token: checked against another key, its
// signature fails and the page warns that its claims are untrusted.
const String _exampleJwt =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI'
    '6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ.SflKxwRJSMeKKF2QT4fwpMeJf36POk6y'
    'JV_adQssw5c';

// --- States -----------------------------------------------------------------

/// Every state, in the order of the home list (home first, the native pages
/// where home lists them).
final List<Screen> screens = <Screen>[
  // Home (family E).
  const Screen(
    'home',
    small: true,
    shows: <String>['app-title-heading', 'open-dotnet-test'],
    showsText: <String>['app.description'],
  ),
  const Screen(
    'home-pt',
    language: 'pt-BR',
    shows: <String>['app-title-heading', 'open-dotnet-test'],
    showsText: <String>['app.description'],
  ),
  // Scrolled to the end: the appearance and language panels.
  const Screen(
    'home-preferences',
    shows: <String>['theme-selector', 'language-selector'],
    revealEnd: true,
  ),
  const Screen(
    'home-theme-saved',
    storedTheme: StoredTheme.other,
    steps: <Step>[ChooseCaptureTheme()],
    shows: <String>['theme-status'],
    reveal: 'theme-status',
    revealAlignment: 1,
  ),
  const Screen(
    'home-theme-not-saved',
    storedTheme: StoredTheme.other,
    writeFails: true,
    steps: <Step>[ChooseCaptureTheme()],
    shows: <String>['theme-status'],
    reveal: 'theme-status',
    revealAlignment: 1,
  ),
  // A native build with update checks: home's update button, scrolled to.
  const Screen(
    'home-update',
    updateChecker: _updateAvailable,
    shows: <String>['open-update-check'],
    reveal: 'open-update-check',
    revealAlignment: 0.5,
  ),

  // .NET and the other native pages (family D).
  const Screen(
    'dotnet-test-form',
    at: '/dotnet/test',
    shows: <String>['dotnet-test-base', 'dotnet-test'],
    hides: <String>['dotnet-test-status'],
  ),
  // A finished run: its failure, the report's paths and the console output
  // in one panel.
  Screen(
    'dotnet-test-result',
    page: _dotnetTestFailing,
    steps: const <Step>[Tap('dotnet-test')],
    shows: const <String>[
      'dotnet-test-status',
      'dotnet-test-paths',
      'dotnet-test-diagnostics',
    ],
    showsText: const <String>['error.dotnet.testFailed'],
  ),
  Screen(
    'dotnet-test-unsupported',
    page: _dotnetTestUnsupported,
    shows: const <String>['dotnet-test'],
    showsText: const <String>['error.dotnet.testUnsupported'],
  ),
  const Screen(
    'dotnet-build-form',
    at: '/dotnet/build',
    small: true,
    shows: <String>['dotnet-source', 'dotnet-build'],
    hides: <String>['dotnet-status'],
  ),
  Screen(
    'dotnet-build-running',
    page: _dotnetBuildRunning,
    settles: false,
    steps: const <Step>[
      Tap('dotnet-build', settles: false, wait: Duration(milliseconds: 300)),
    ],
    shows: const <String>['dotnet-cancel', 'dotnet-status'],
    disabled: const <String>['dotnet-build'],
  ),
  Screen(
    'dotnet-build-failure',
    page: _dotnetBuildFailing,
    steps: const <Step>[Tap('dotnet-build')],
    shows: const <String>['dotnet-status', 'dotnet-diagnostics'],
    showsText: const <String>['error.dotnet.commandFailed'],
  ),
  Screen(
    'dotnet-build-unsupported',
    page: _dotnetBuildUnsupported,
    shows: const <String>['dotnet-build'],
    showsText: const <String>['error.dotnet.unsupported'],
  ),
  const Screen(
    'dotnet-clean-form',
    at: '/dotnet/clean',
    shows: <String>['dotnet-clean-root', 'dotnet-clean-preview'],
  ),
  Screen(
    'dotnet-clean-preview',
    page: _dotnetCleanFake,
    steps: const <Step>[Tap('dotnet-clean-preview')],
    shows: const <String>['dotnet-clean-delete'],
  ),
  Screen(
    'dotnet-clean-confirm',
    page: _dotnetCleanFake,
    small: true,
    keepScroll: true,
    steps: const <Step>[
      Tap('dotnet-clean-preview'),
      Tap('dotnet-clean-delete'),
    ],
    shows: const <String>['dotnet-clean-cancel', 'dotnet-clean-confirm'],
  ),
  Screen(
    'dotnet-clean-unsupported',
    page: _dotnetCleanUnsupported,
    showsText: const <String>['dotnetClean.unsupported'],
    hides: const <String>['dotnet-clean-preview'],
  ),
  const Screen(
    'dotnet-bump-form',
    at: '/dotnet/bump',
    shows: <String>['dotnet-bump-project', 'dotnet-bump-apply'],
  ),
  Screen(
    'dotnet-bump-running',
    page: _dotnetBumpRunning,
    settles: false,
    steps: const <Step>[
      Enter('dotnet-bump-version', '2.0.0'),
      Tap(
        'dotnet-bump-apply',
        settles: false,
        wait: Duration(milliseconds: 300),
      ),
    ],
    disabled: const <String>['dotnet-bump-apply'],
  ),
  Screen(
    'dotnet-bump-unsupported',
    page: _dotnetBumpUnsupported,
    showsText: const <String>['dotnetBump.unsupported'],
    hides: const <String>['dotnet-bump-apply'],
  ),
  const Screen(
    'dotnet-init-min-form',
    at: '/dotnet/init-min',
    shows: <String>['dotnet-minimal-json-mode', 'dotnet-minimal-create'],
  ),
  Screen(
    'dotnet-init-min-unsupported',
    page: _minimalLibraryUnsupported,
    showsText: const <String>['dotnetMinimal.unsupported'],
  ),
  const Screen(
    'type-periodic-form',
    at: '/terminal/type-periodic',
    shows: <String>['type-periodic-start', 'type-periodic-stop'],
  ),
  const Screen(
    'update-check-form',
    at: '/update/check',
    updateChecker: _updateAvailable,
    shows: <String>['update-check-action'],
    hides: <String>['update-check-status'],
  ),
  const Screen(
    'update-check-checking',
    at: '/update/check',
    settles: false,
    updateChecker: _updateNeverAnswers,
    steps: <Step>[
      Tap(
        'update-check-action',
        settles: false,
        wait: Duration(milliseconds: 300),
      ),
    ],
    shows: <String>['update-check-progress'],
    disabled: <String>['update-check-action'],
  ),
  const Screen(
    'update-check-available',
    at: '/update/check',
    updateChecker: _updateAvailable,
    steps: <Step>[Tap('update-check-action')],
    shows: <String>['update-check-status', 'update-apply-action'],
  ),
  const Screen(
    'update-check-confirm',
    at: '/update/check',
    updateChecker: _updateAvailable,
    keepScroll: true,
    steps: <Step>[Tap('update-check-action'), Tap('update-apply-action')],
    shows: <String>['update-apply-cancel', 'update-apply-confirm'],
  ),

  // Data and text (family A).
  const Screen(
    'checksum-generate-result',
    at: '/checksum/generate',
    steps: <Step>[
      Enter('checksum-generate-input', 'Chimera developer toolbox'),
      Tap('checksum-generate-submit'),
    ],
    shows: <String>['checksum-generate-result'],
  ),
  const Screen(
    'cron-result',
    at: '/cron/parse',
    steps: <Step>[Tap('cron-submit')],
    shows: <String>['cron-result'],
  ),
  const Screen(
    'json-table-empty',
    at: '/json/array-to-table',
    shows: <String>['json-table-input', 'json-table-submit'],
    hides: <String>['json-table-result'],
  ),
  // The table wider than the window, scrolled to.
  const Screen(
    'json-table-wide',
    at: '/json/array-to-table',
    steps: <Step>[
      Enter('json-table-input', _wideJsonArray),
      Tap('json-table-submit'),
    ],
    shows: <String>['json-table-result'],
    reveal: 'json-table-result',
  ),
  const Screen(
    'json-csv-result',
    at: '/json/array-to-csv',
    steps: <Step>[
      Enter('json-csv-input', _wideJsonArray),
      Tap('json-csv-submit'),
    ],
    shows: <String>['json-csv-result'],
  ),
  const Screen(
    'json-yaml-result',
    at: '/json/to-yaml',
    steps: <Step>[
      Enter('json-yaml-input', _wideJsonArray),
      Tap('json-yaml-submit'),
    ],
    shows: <String>['json-yaml-result'],
  ),
  const Screen(
    'json-format-result',
    at: '/json/format',
    steps: <Step>[
      Enter(
        'json-format-input',
        '{"name":"Chimera","tools":52,"platforms":["web","linux","windows"],'
            '"nested":{"ok":true,"ratio":0.75}}',
      ),
      Tap('json-format-submit'),
    ],
    shows: <String>['json-format-result'],
  ),
  const Screen(
    'json-format-failure',
    at: '/json/format',
    steps: <Step>[
      Enter('json-format-input', '{"name": "Chimera", "tools": }'),
      Tap('json-format-submit'),
    ],
    shows: <String>['json-format-error'],
  ),
  const Screen(
    'sql-format-result',
    at: '/sql/format',
    steps: <Step>[
      Enter(
        'sql-format-input',
        'select u.id, u.name, count(o.id) as orders from users u left join '
            'orders o on o.user_id = u.id where u.active = 1 group by u.id, '
            'u.name order by orders desc',
      ),
      Tap('sql-format-submit'),
    ],
    shows: <String>['sql-format-result'],
  ),
  const Screen(
    'xml-format-result',
    at: '/xml/format',
    steps: <Step>[
      Enter(
        'xml-format-input',
        '<note priority="high"><to>Ada</to><from>Charles</from>'
            '<body>The engine is ready.</body></note>',
      ),
      Tap('xml-format-submit'),
    ],
    shows: <String>['xml-format-result'],
  ),
  const Screen(
    'date-result',
    at: '/date/convert',
    steps: <Step>[Tap('date-submit')],
    shows: <String>['date-result'],
  ),
  const Screen(
    'number-base-result',
    at: '/number/convert-base',
    steps: <Step>[Tap('number-base-submit')],
    shows: <String>['number-base-result'],
  ),
  const Screen(
    'base64-decode-text',
    at: '/base64/decode',
    steps: <Step>[
      Enter(
        'base64-decode-input',
        'SGVsbG8sIENoaW1lcmEhIEEgZGV2ZWxvcGVyIHRvb2xib3gu',
      ),
      Tap('base64-decode-submit'),
    ],
    shows: <String>['base64-decode-result'],
  ),
  // The image preview, decoded by the engine outside the test's clock.
  const Screen(
    'base64-decode-image',
    at: '/base64/decode',
    steps: <Step>[
      EnterQrAsBase64('base64-decode-input'),
      Tap('base64-decode-mode-binary'),
      Tap('base64-decode-submit'),
      AwaitDecoded('base64-decode-preview'),
    ],
    shows: <String>['base64-decode-preview', 'base64-decode-mode-binary'],
    reveal: 'base64-decode-preview',
    revealAlignment: 0.5,
  ),
  const Screen(
    'base64-encode-file',
    at: '/base64/encode',
    steps: <Step>[Tap('base64-encode-file')],
    shows: <String>['base64-encode-file-summary'],
  ),
  const Screen(
    'text-escape-result',
    at: '/text/escape',
    steps: <Step>[
      Enter('text-escape-input', 'Line one\n"Quoted" and\ttabbed \\ path'),
      Tap('text-escape-submit'),
    ],
    shows: <String>['text-escape-result'],
  ),
  const Screen(
    'text-unescape-result',
    at: '/text/unescape',
    steps: <Step>[
      Enter('text-unescape-input', r'Line one\n\"Quoted\" and\ttabbed \\ path'),
      Tap('text-unescape-submit'),
    ],
    shows: <String>['text-unescape-result'],
  ),
  const Screen(
    'text-transform-result',
    at: '/text/transform',
    steps: <Step>[Tap('text-transform-submit')],
    shows: <String>['text-transform-result'],
  ),

  // Side by side (family C).
  const Screen(
    'text-compare-empty',
    at: '/text/compare',
    steps: <Step>[
      Enter('text-compare-left-input', ''),
      Enter('text-compare-right-input', ''),
    ],
    shows: <String>['text-compare-left-input', 'text-compare-right-input'],
    hides: <String>['text-compare-result'],
  ),
  const Screen(
    'text-compare-differences',
    at: '/text/compare',
    small: true,
    steps: <Step>[
      Enter(
        'text-compare-left-input',
        'The quick brown fox\njumps over the lazy dog\nand runs away.',
      ),
      Enter(
        'text-compare-right-input',
        'The quick red fox\njumps over the lazy dog\nand sleeps.',
      ),
      Tap('text-compare-submit'),
    ],
    shows: <String>['text-compare-result', 'text-compare-spans'],
  ),
  const Screen(
    'list-compare-differences',
    at: '/list/compare',
    steps: <Step>[
      Enter('list-compare-left-input', 'apple\nbanana\ncherry\ndate'),
      Enter('list-compare-right-input', 'banana\ncherry\nelderberry\nfig'),
      Tap('list-compare-submit'),
    ],
    shows: <String>['list-compare-left-only-semantics'],
  ),
  // The left list's file could not be read.
  const Screen(
    'list-compare-failure',
    at: '/list/compare',
    steps: <Step>[Tap('list-compare-left-file')],
    shows: <String>['list-compare-error'],
  ),
  const Screen(
    'text-analyze-result',
    at: '/text/analyze',
    steps: <Step>[
      Enter(
        'text-analyze-input',
        'Chimera is a developer toolbox.\nIt encodes, formats and compares '
            'text.\n\nIt runs on the web, Linux and Windows.',
      ),
      Tap('text-analyze-submit'),
    ],
    shows: <String>['text-analyze-result-semantics'],
  ),

  // Encoders (family A).
  const Screen(
    'certificate-inspect-result',
    at: '/certificate/inspect',
    steps: <Step>[
      EnterCertificate('certificate-inspect-input'),
      Tap('certificate-inspect-submit'),
    ],
    shows: <String>['certificate-inspect-metadata-scroll'],
  ),
  const Screen(
    'certificate-inspect-failure',
    at: '/certificate/inspect',
    steps: <Step>[
      Enter('certificate-inspect-input', 'This is not a certificate.'),
      Tap('certificate-inspect-submit'),
    ],
    shows: <String>['certificate-inspect-error'],
  ),
  const Screen(
    'certificate-convert-result',
    at: '/certificate/convert',
    steps: <Step>[
      EnterCertificate('certificate-convert-input'),
      Tap('certificate-convert-submit'),
    ],
    shows: <String>['certificate-convert-result'],
  ),
  const Screen(
    'gzip-compress-result',
    at: '/gzip/compress',
    steps: <Step>[
      Enter(
        'gzip-compress-input',
        'Chimera compresses repeated text well. Chimera compresses repeated '
            'text well. Chimera compresses repeated text well.',
      ),
      Tap('gzip-compress-submit'),
    ],
    shows: <String>['gzip-compress-result'],
  ),
  const Screen(
    'gzip-decompress-result',
    at: '/gzip/decompress',
    steps: <Step>[
      Tap('gzip-decompress-file'),
      Tap('gzip-decompress-mode-text'),
      Tap('gzip-decompress-submit'),
    ],
    shows: <String>['gzip-decompress-result'],
  ),
  const Screen(
    'lorem-result',
    at: '/lorem/generate',
    steps: <Step>[Tap('lorem-generate')],
    shows: <String>['lorem-result'],
  ),
  // The long result, in its scroll box.
  const Screen(
    'lorem-long',
    at: '/lorem/generate',
    steps: <Step>[Enter('lorem-count', '12'), Tap('lorem-generate')],
    shows: <String>['lorem-result'],
    reveal: 'lorem-result',
  ),
  const Screen(
    'password-empty',
    at: '/password/generate',
    shows: <String>['password-length', 'password-generate'],
    hides: <String>['password-result'],
  ),
  const Screen(
    'password-result',
    at: '/password/generate',
    small: true,
    steps: <Step>[Tap('password-generate')],
    shows: <String>['password-result'],
  ),
  const Screen(
    'password-failure',
    at: '/password/generate',
    steps: <Step>[Enter('password-length', '0'), Tap('password-generate')],
    shows: <String>['password-error'],
  ),
  const Screen(
    'uuid-result',
    at: '/uuid/generate',
    steps: <Step>[Enter('uuid-count', '5'), Tap('uuid-generate')],
    shows: <String>['uuid-result'],
  ),
  const Screen(
    'card-result',
    at: '/card/generate',
    steps: <Step>[Tap('card-generate')],
    shows: <String>['card-result'],
  ),
  const Screen(
    'identity-document-result',
    at: '/document/generate',
    steps: <Step>[Tap('identity-document-generate')],
    shows: <String>['identity-document-result'],
  ),
  const Screen(
    'person-result',
    at: '/person/generate',
    steps: <Step>[Tap('person-generate')],
    shows: <String>['person-result'],
  ),
  const Screen(
    'hash-generate-result',
    at: '/hash/generate',
    steps: <Step>[
      Enter('hash-generate-input', 'Chimera developer toolbox'),
      Choose('hash-generate-algorithm', 'MD5'),
      Tap('hash-generate-submit'),
    ],
    shows: <String>['hash-generate-result', 'hash-generate-warning'],
  ),
  // The context menu open over the page.
  const Screen(
    'html-encode-context',
    at: '/html/encode',
    keepScroll: true,
    steps: <Step>[Choose('html-encode-context', null)],
    shows: <String>['html-encode-context'],
    showsText: <String>['htmlEncode.contextDoubleQuotedAttribute'],
  ),
  const Screen(
    'html-encode-result',
    at: '/html/encode',
    steps: <Step>[
      Enter(
        'html-encode-input',
        '<a href="https://example.com/?q=1&r=2">Tom & Jerry\'s</a>',
      ),
      Tap('html-encode-submit'),
    ],
    shows: <String>['html-encode-result'],
  ),
  const Screen(
    'url-encode-empty',
    at: '/url/encode',
    shows: <String>['url-encode-input', 'url-encode-submit'],
    hides: <String>['url-encode-result', 'url-encode-error'],
  ),
  const Screen(
    'url-encode-result',
    at: '/url/encode',
    small: true,
    steps: <Step>[
      Enter(
        'url-encode-input',
        'https://example.com/search?q=chimera toolbox&lang=pt-BR',
      ),
      Tap('url-encode-submit'),
    ],
    shows: <String>['url-encode-result'],
  ),
  // A file that is not UTF-8: the encoder refuses it.
  const Screen(
    'url-encode-failure',
    at: '/url/encode',
    small: true,
    steps: <Step>[Tap('url-encode-file'), Tap('url-encode-submit')],
    shows: <String>['url-encode-error'],
  ),
  const Screen(
    'cipher-encode-result',
    at: '/cipher/encode',
    steps: <Step>[
      Enter('cipher-encode-input', 'Attack at dawn, from the north gate.'),
      Enter('cipher-encode-shift', '3'),
      Tap('cipher-encode-submit'),
    ],
    shows: <String>['cipher-encode-result'],
  ),
  const Screen(
    'cipher-decode-failure',
    at: '/cipher/decode',
    steps: <Step>[
      Enter('cipher-decode-input', 'Dwwdfn dw gdzq.'),
      Enter('cipher-decode-shift', 'three'),
      Tap('cipher-decode-submit'),
    ],
    shows: <String>['cipher-decode-error'],
  ),
  const Screen(
    'alphabet-encode-result',
    at: '/alphabet/encode',
    steps: <Step>[
      Enter('alphabet-encode-input', 'Chimera toolbox'),
      Tap('alphabet-encode-submit'),
    ],
    shows: <String>['alphabet-encode-result'],
  ),
  const Screen(
    'alphabet-decode-result',
    at: '/alphabet/decode',
    steps: <Step>[
      Enter('alphabet-decode-input', '-.-. .... .. -- . .-. .-'),
      Tap('alphabet-decode-submit'),
    ],
    shows: <String>['alphabet-decode-result'],
  ),
  // The long result, in its 240 px scroll box.
  Screen(
    'url-decode-long',
    at: '/url/decode',
    steps: <Step>[
      Enter(
        'url-decode-input',
        List<String>.filled(12, _longEncodedQuery).join(),
      ),
      Tap('url-decode-submit'),
    ],
    shows: const <String>['url-decode-result'],
    reveal: 'url-decode-result',
  ),
  const Screen(
    'url-decode-failure',
    at: '/url/decode',
    steps: <Step>[
      Enter('url-decode-input', 'name%3DAda%2'),
      Tap('url-decode-submit'),
    ],
    shows: <String>['url-decode-error'],
  ),
  const Screen(
    'html-decode-result',
    at: '/html/decode',
    steps: <Step>[
      Enter(
        'html-decode-input',
        '&lt;p class=&quot;note&quot;&gt;Fish &amp; chips&lt;/p&gt;',
      ),
      Tap('html-decode-submit'),
    ],
    shows: <String>['html-decode-result'],
  ),
  const Screen(
    'jwt-create-result',
    at: '/jwt/create',
    steps: <Step>[
      Enter(
        'jwt-create-claims',
        '{"sub":"1234567890","name":"Ada Lovelace","admin":true}',
      ),
      Enter('jwt-create-key', _jwtSecret),
      Tap('jwt-create-submit'),
    ],
    shows: <String>['jwt-create-result'],
  ),
  const Screen(
    'jwt-inspect-untrusted',
    at: '/jwt/inspect',
    steps: <Step>[
      Enter('jwt-inspect-token', _exampleJwt),
      Enter('jwt-inspect-key', 'another-secret-also-of-32-bytes-or-more'),
      Tap('jwt-inspect-submit'),
    ],
    shows: <String>['jwt-inspect-result', 'jwt-inspect-untrusted'],
  ),
  // The 320 px preview.
  const Screen(
    'qr-encode-preview',
    at: '/qr/encode',
    small: true,
    steps: <Step>[
      Enter('qr-encode-input', qrText),
      Tap('qr-encode-submit'),
      AwaitDecoded('qr-encode-preview'),
    ],
    shows: <String>['qr-encode-preview'],
    reveal: 'qr-encode-preview',
    revealAlignment: 0.5,
  ),
  const Screen(
    'qr-decode-result',
    at: '/qr/decode',
    steps: <Step>[Tap('qr-decode-file'), Tap('qr-decode-submit')],
    shows: <String>['qr-decode-result'],
  ),

  // The scaffolding pages (family D).
  const Screen(
    'dotnet-library-form',
    at: '/dotnet/init-lib',
    shows: <String>['dotnet-library-create'],
  ),
  const Screen(
    'project-template-form',
    at: '/project/from-template',
    shows: <String>['scaffold-destination', 'scaffold-create'],
  ),
  const Screen(
    'dotnet-tag-form',
    at: '/dotnet/tag',
    shows: <String>['dotnet-tag-project', 'dotnet-tag-create'],
  ),
  const Screen(
    'dotnet-project-form',
    at: '/dotnet/init-project',
    shows: <String>['dotnet-project-name', 'dotnet-project-create'],
  ),
];

/// Types the repository's test certificate into the field of [key].
final class EnterCertificate extends Step {
  const EnterCertificate(this.key);

  final String key;

  @override
  Future<void> run(WidgetTester tester, Shot shot) =>
      Enter(key, Fixtures.loaded.certificatePem).run(tester, shot);
}

/// Types the QR fixture's PNG, in Base64, into the field of [key].
final class EnterQrAsBase64 extends Step {
  const EnterQrAsBase64(this.key);

  final String key;

  @override
  Future<void> run(WidgetTester tester, Shot shot) =>
      Enter(key, base64.encode(Fixtures.loaded.qrPng)).run(tester, shot);
}
