import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Bifrost's one rule (`docs/adopting.md` in Bifrost): the application
/// changes its look through the theme and the shared widgets, never by
/// restyling a Material widget where it is used, and never with a colour of
/// its own. Colours come from `Theme.of(context)` or `BifrostColors.of`.
///
/// The application's theme is `ChimeraTheme`, which calls
/// `BifrostTheme.light(` and `.dark(`: named constructors, not a `…Theme(`
/// widget or a `ThemeData(`, so it needs no exception.
void main() {
  /// The files still allowed to restyle by hand, each with the task of the
  /// plan (`docs/superpowers/plans/2026-12-26-bifrost-redesign.md`) that
  /// clears it. The list shrinks as the pages are restyled, to the one file
  /// whose exceptions are named and bounded.
  const allowed = <String, String>{
    'lib/alphabet_decode_page.dart':
        'Task 6: five buttons sized by hand with styleFrom',
    'lib/alphabet_encode_page.dart':
        'Task 6: five buttons sized by hand with styleFrom',
    'lib/cipher_decode_page.dart':
        'Task 6: four buttons sized by hand with styleFrom',
    'lib/cipher_encode_page.dart':
        'Task 6: four buttons sized by hand with styleFrom',
    'lib/look.dart':
        'primaryActionStyle builds the ButtonStyle of the filled button '
        'for an ElevatedButton, each property read from the theme state by '
        'state (the theme\'s filled style leaves its enabled fill and label '
        'to FilledButton\'s defaults); no value is typed',
  };

  /// What no file outside [allowed] may write, and why.
  final forbidden = <String, RegExp>{
    // `Color(0x…)`, `Colors.red`, `Color.fromARGB(…)`, `Color.fromRGBO(…)`;
    // not `BifrostColors.of`, `Color.lerp` or a variable of type `Color`.
    'a colour literal': RegExp(
      r'\bColors?\s*\.\s*(?!of\b|lerp\b)[a-zA-Z]|\bColor\s*\(|\bColor\s*\.\s*from',
    ),
    'a button styled by hand': RegExp(r'\bstyleFrom\s*\('),
    'a ButtonStyle built by hand': RegExp(r'\bButtonStyle\s*\('),
    // `Theme` cannot be built without `data`, wherever it is passed.
    'a theme overridden for a subtree': RegExp(r'\bTheme\s*\('),
    // IconTheme, ListTileTheme, FilledButtonTheme and the rest of their
    // kind, built or merged; not `BifrostTheme.light(`.
    'a component theme overridden for a subtree': RegExp(
      r'\b[A-Z]\w*Theme\s*(?:\.\s*merge\s*)?\(',
    ),
    // ThemeData and every component's …ThemeData, built or derived.
    'a ThemeData built by hand': RegExp(r'\b\w*ThemeData\s*(?:\.\s*\w+\s*)?\('),
    'the ambient theme changed and passed on': RegExp(
      r'(?:\bTheme\s*\.\s*of\s*\([^)]*\)|\b\w*[tT]heme|\bcolorScheme)'
      r'\s*\.\s*copyWith\s*\(',
    ),
  };

  /// The application's own sources by their path from the package's root,
  /// with `/` on every platform, each with its comment lines taken out.
  Map<String, String> sources() => {
    for (final entity in Directory('lib').listSync(recursive: true))
      if (entity is File && entity.path.endsWith('.dart'))
        entity.path.replaceAll(r'\', '/'): entity
            .readAsLinesSync()
            .where((line) => !line.trimLeft().startsWith('//'))
            .join('\n'),
  };

  List<String> matches(String source) => [
    for (final MapEntry(key: what, value: pattern) in forbidden.entries)
      if (pattern.hasMatch(source)) what,
  ];

  test(
    'GivenEachWayOfRestylingByHand_WhenItIsWritten_ThenAPatternCatchesIt',
    () {
      const samples = <String>[
        'const Color(0xFF6750A4)',
        'Colors.red',
        'Color.fromARGB(255, 0, 0, 0)',
        'Color.fromRGBO(0, 0, 0, 1)',
        'OutlinedButton.styleFrom(minimumSize: const Size(48, 48))',
        'ButtonStyle(backgroundColor: x)',
        'Theme(data: theme, child: x)',
        'Theme(\n  key: k,\n  data: theme,\n  child: x,\n)',
        'IconTheme(data: d, child: x)',
        'ListTileTheme.merge(dense: true, child: x)',
        'ThemeData(brightness: Brightness.dark)',
        'ThemeData.light()',
        'FilledButtonThemeData(style: s)',
        'Theme.of(context).copyWith(dividerColor: c)',
        'theme.copyWith(dividerColor: c)',
        'Theme.of(context).textTheme.copyWith(bodyMedium: s)',
        'Theme.of(context).colorScheme.copyWith(primary: c)',
      ];

      expect(
        [
          for (final sample in samples)
            if (matches(sample).isEmpty) sample,
        ],
        isEmpty,
        reason: 'no pattern catches these',
      );
    },
  );

  test('GivenTheThemesOwnCode_WhenItIsWritten_ThenNoPatternMatchesIt', () {
    const samples = <String>[
      'BifrostTheme.light(accent: BifrostAccents.chimera)',
      'BifrostTheme.dark(accent: BifrostAccents.chimera)',
      'static ThemeData light({bool web = kIsWeb}) =>',
      'theme: ChimeraTheme.light(),',
      'BifrostColors.of(context).accent',
      'Theme.of(context).colorScheme.error',
      'final Color foreground = scheme.primary;',
      'Color.lerp(a, b, t)',
    ];

    expect(
      {
        for (final sample in samples)
          if (matches(sample).isNotEmpty) sample: matches(sample),
      },
      isEmpty,
      reason: 'these are how the look is meant to be written',
    );
  });

  test('GivenLib_WhenScanned_ThenNoColourLiteralOrThemeOverrideIsOutsideTheNamedFiles', () {
    final offenders = [
      for (final MapEntry(key: path, value: source) in sources().entries)
        if (!allowed.containsKey(path))
          for (final what in matches(source)) '$path: $what',
    ];

    expect(
      offenders,
      isEmpty,
      reason:
          'The look comes from the theme and the tokens. Fix it in '
          'Bifrost, or name the exception here with its reason:\n'
          '${offenders.join('\n')}',
    );
  });

  test('GivenTheNamedFiles_WhenScanned_ThenEachStillRestylesByHand', () {
    // The complement: a named file that no longer needs its exception is
    // an allowance the next change could use unnoticed. Take it out.
    final all = sources();

    expect(
      [
        for (final path in allowed.keys)
          if (matches(all[path] ?? '').isEmpty) path,
      ],
      isEmpty,
      reason: 'these no longer restyle by hand: remove them from the list',
    );
  });
}
