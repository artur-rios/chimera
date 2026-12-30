/// Chimera's icon set, pinned by length and fingerprint, so a test that needs
/// nothing outside this repository can tell the logo from Flutter's
/// placeholder (or from any other file put in its place). The fingerprint is
/// 64-bit FNV-1a, written out below: it tells files apart, it is no security
/// check, and it keeps this package free of a cryptographic package.
///
/// Packaging is not this set's concern: the Linux package installs no icon of
/// its own and the Windows installer names none (`deploy/`); the Linux
/// window's icon is the one the runner loads from beside the bundle's data.
///
/// The files come from the design system: Bifrost renders them into
/// `logos/chimera/dist/` and this package keeps a byte-for-byte copy of each
/// ([iconSources] says which file goes where; the app does not fetch them at
/// build time). The table below was generated from that `dist/`, not from the
/// copies, at the Bifrost commit [iconSetCommit] names, so the tests show
/// each copy is still Bifrost's file.
///
/// When Bifrost renders the set again: copy the files of its
/// `logos/chimera/dist/` here as [iconSources] maps them, then refresh the
/// table (between the markers below) with, from `apps/chimera_gui` and with
/// Bifrost's checkout beside the repository:
///
///     dart run test/support/icon_fingerprints.dart --write [<dist>]
///     dart format test/support/icon_fingerprints.dart
///
/// `<dist>` defaults to `../../../bifrost/logos/chimera/dist`. Without
/// `--write` it prints the table instead of rewriting this file.
library;

import 'dart:io';

void main(List<String> arguments) {
  final paths = arguments.where((a) => !a.startsWith('--')).toList();
  final dist = paths.isEmpty ? bifrostDist : paths.first;
  final commit = Process.runSync('git', [
    '-C',
    dist,
    'log',
    '-1',
    '--format=%H',
    '--',
    '.',
  ]).stdout.toString().trim();

  final table = StringBuffer()
    ..writeln(
      '/// The Bifrost commit whose `logos/chimera/dist/` the table was',
    )
    ..writeln('/// generated from.')
    ..writeln("const iconSetCommit = '$commit';")
    ..writeln()
    ..writeln(
      "/// Each file's path here to the length and fingerprint of Bifrost's.",
    )
    ..writeln('const iconFingerprints = <String, ({int length, String fnv})>{');
  for (final MapEntry(key: path, value: source) in iconSources.entries) {
    final bytes = File('$dist/$source').readAsBytesSync();
    table.writeln(
      "  '$path': (length: ${bytes.length}, fnv: '${fingerprint(bytes)}'),",
    );
  }
  table.writeln('};');

  if (!arguments.contains('--write')) {
    stdout.write(table);
    return;
  }
  final file = File('test/support/icon_fingerprints.dart');
  final source = file.readAsStringSync();
  const begin = '// BEGIN TABLE\n';
  const end = '// END TABLE';
  final start = source.lastIndexOf(begin);
  final stop = source.lastIndexOf(end);
  file.writeAsStringSync(
    '${source.substring(0, start + begin.length)}$table'
    '${source.substring(stop)}',
  );
}

/// Where Bifrost's rendered set is when its checkout stands beside the
/// repository (this package is `apps/chimera_gui` of it, and the tests run
/// from here). A test that compares against it skips when it is absent.
const bifrostDist = '../../../bifrost/logos/chimera/dist';

/// Every file of the set: its path in this package to its path in Bifrost's
/// `logos/chimera/dist/`.
final iconSources = <String, String>{
  for (final name in [
    'favicon.svg',
    'favicon.png',
    'favicon-16.png',
    'favicon-48.png',
    'apple-touch-icon.png',
    'icons/Icon-192.png',
    'icons/Icon-512.png',
    'icons/Icon-maskable-192.png',
    'icons/Icon-maskable-512.png',
  ])
    'web/$name': 'web/$name',
  'windows/runner/resources/app_icon.ico': 'windows/app_icon.ico',
  'linux/runner/resources/app_icon.png': 'linux/icon-256.png',
  'assets/brand/mark.png': 'flutter/mark.png',
  'assets/brand/2.0x/mark.png': 'flutter/2.0x/mark.png',
  'assets/brand/3.0x/mark.png': 'flutter/3.0x/mark.png',
};

/// 64-bit FNV-1a of [bytes], as 16 hex digits.
String fingerprint(List<int> bytes) {
  var hash = 0xcbf29ce484222325;
  for (final byte in bytes) {
    hash = (hash ^ byte) * 0x100000001b3;
  }
  String half(int value) =>
      (value & 0xffffffff).toRadixString(16).padLeft(8, '0');
  return '${half(hash >>> 32)}${half(hash)}';
}

/// The width and height a PNG's header (IHDR) declares.
(int, int) pngSize(List<int> bytes) {
  int word(int at) =>
      bytes[at] << 24 |
      bytes[at + 1] << 16 |
      bytes[at + 2] << 8 |
      bytes[at + 3];
  return (word(16), word(20));
}

/// The fingerprints of the icons `flutter create` writes (Flutter 3.50.4's
/// templates): none may remain in the application.
const flutterPlaceholders = {
  // web/favicon.png
  'e6e1f4e735564d9c',
  // web/icons/Icon-192.png
  '91defd01fe5f1ed9',
  // web/icons/Icon-512.png
  '68c772d4d3c240b7',
  // web/icons/Icon-maskable-192.png
  '5a529e59b2fd3a9c',
  // web/icons/Icon-maskable-512.png
  'a7ac5889059ea64b',
  // windows/runner/resources/app_icon.ico
  'c96fb0dc2f79b3f5',
};

// BEGIN TABLE
/// The Bifrost commit whose `logos/chimera/dist/` the table was
/// generated from.
const iconSetCommit = '1416cb6f4808c68ff490580f28b76617abc3b292';

/// Each file's path here to the length and fingerprint of Bifrost's.
const iconFingerprints = <String, ({int length, String fnv})>{
  'web/favicon.svg': (length: 503, fnv: '8e58f4255c8b784b'),
  'web/favicon.png': (length: 817, fnv: 'c9340322cead3d17'),
  'web/favicon-16.png': (length: 497, fnv: '90ede2670c4c17fe'),
  'web/favicon-48.png': (length: 1162, fnv: '09415a317f04aba6'),
  'web/apple-touch-icon.png': (length: 2938, fnv: 'b33aa741227a46c5'),
  'web/icons/Icon-192.png': (length: 4492, fnv: '218faf980a87fb55'),
  'web/icons/Icon-512.png': (length: 12986, fnv: '7e9e4f05ad93ed8c'),
  'web/icons/Icon-maskable-192.png': (length: 2648, fnv: '6bffd50118814285'),
  'web/icons/Icon-maskable-512.png': (length: 7785, fnv: 'aa4dfd80afcacd34'),
  'windows/runner/resources/app_icon.ico': (
    length: 48982,
    fnv: '2b81cd156c05f37b',
  ),
  'linux/runner/resources/app_icon.png': (
    length: 5960,
    fnv: '958ea47a6016558a',
  ),
  'assets/brand/mark.png': (length: 817, fnv: 'c9340322cead3d17'),
  'assets/brand/2.0x/mark.png': (length: 1431, fnv: 'c970f53b1e647ed3'),
  'assets/brand/3.0x/mark.png': (length: 2068, fnv: '7b9d84aa38537e89'),
};
// END TABLE
