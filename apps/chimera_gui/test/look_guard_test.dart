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
  /// The files still allowed to restyle by hand, each with the patterns
  /// of [forbidden] it may match, and why. A pattern given a count may match
  /// exactly that many times; one given null, any number of times. Every
  /// other pattern stays forbidden in the file. The page files carry the
  /// task of the plan (`docs/superpowers/plans/2026-12-26-bifrost-redesign.md`)
  /// that clears them; the list shrinks as the pages are restyled, to the
  /// one file whose exceptions are named and bounded.
  const allowed = <String, ({String reason, Map<String, int?> may})>{
    // Bounded to the one ButtonStyle primaryActionStyle and
    // tonalActionStyle share: a second one, or any other way of restyling
    // by hand, in the file every page draws from is caught as anywhere else.
    'lib/look.dart': (
      reason:
          'primaryActionStyle builds the ButtonStyle of the filled button '
          'for an ElevatedButton, and tonalActionStyle that of the elevated '
          'button for a FilledButton, through one builder, each property '
          'read from the theme state by state (a theme style leaves its '
          "enabled fill and label to the button's defaults); no value is "
          'typed',
      may: {'a ButtonStyle built by hand': 1},
    ),
  };

  /// What no file outside [allowed] may write, and why.
  final forbidden = <String, RegExp>{
    // `Color(0x…)`, `Colors.red`, `Color.fromARGB(…)`, `Color.fromRGBO(…)`;
    // not `BifrostColors.of`, `Color.lerp` or a variable of type `Color`.
    'a colour literal': RegExp(
      r'\bColors?\s*\.\s*(?!of\b|lerp\b)[a-zA-Z]|\bColor\s*\(|\bColor\s*\.\s*from',
    ),
    // The same, written as a dot shorthand (`color: .fromARGB(…)`,
    // `backgroundColor: const .new(…)`): the context type names the class,
    // so the patterns above never see it. Not `alignment: .center` or
    // `padding: .all(8)`, which name no colour or style.
    'a colour or style as a dot shorthand': RegExp(
      r'\b(?:color|backgroundColor|foregroundColor|style)\s*:\s*'
      r'(?:const\s+)?\.\s*\w',
    ),
    // A colour derived from another is a colour of the app's own, however
    // it is spelled: `x.withValues(`, `.withOpacity(`, `.withAlpha(`, and
    // the colour spaces `HSLColor` and `HSVColor`.
    'a colour derived by hand': RegExp(
      r'\.\s*with(?:Values|Opacity|Alpha)\s*\(|\bHS[LV]Color\b',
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

  int count(String source, String what) =>
      forbidden[what]!.allMatches(source).length;

  test(
    'GivenEachWayOfRestylingByHand_WhenItIsWritten_ThenAPatternCatchesIt',
    () {
      const samples = <String>[
        'const Color(0xFF6750A4)',
        'Colors.red',
        'Color.fromARGB(255, 0, 0, 0)',
        'Color.fromRGBO(0, 0, 0, 1)',
        'color: .fromARGB(255, 0, 0, 0),',
        'backgroundColor: const .new(0xFF000000),',
        'foregroundColor:\n  .fromRGBO(0, 0, 0, 1),',
        'style: .styleFrom(minimumSize: const Size(48, 48)),',
        'scheme.primary.withValues(alpha: 0.5)',
        'scheme.primary.withOpacity(0.5)',
        'scheme.primary.withAlpha(128)',
        'HSLColor.fromColor(c).withLightness(0.5).toColor()',
        'final hsv = HSVColor.fromColor(c);',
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
      'alignment: .center,',
      'padding: .all(8),',
      'crossAxisAlignment: .stretch,',
      'color: scheme.primary,',
      'style: Theme.of(context).textTheme.bodyMedium,',
      'final withValues = 1;',
      'with Opacity',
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

  /// What [source], the file at [path], writes that its exceptions in
  /// [allowed] do not allow: every pattern it is not named for, and a named
  /// one matched another number of times than pinned.
  List<String> offences(String path, String source) {
    final may = allowed[path]?.may ?? const <String, int?>{};
    return [
      for (final what in matches(source))
        if (!may.containsKey(what))
          '$path: $what'
        else if (may[what] case final times? when count(source, what) != times)
          '$path: $what ${count(source, what)} times, allowed $times',
    ];
  }

  test('GivenLib_WhenScanned_ThenNoColourLiteralOrThemeOverrideIsOutsideTheNamedExceptions', () {
    final offenders = [
      for (final MapEntry(key: path, value: source) in sources().entries)
        ...offences(path, source),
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

  test(
    'GivenAnExceptionBoundToOneUse_WhenASecondIsWritten_ThenTheScanCatchesIt',
    () {
      const one = 'ButtonStyle(textStyle: a)';
      const two = 'ButtonStyle(textStyle: a); ButtonStyle(textStyle: b)';

      expect(offences('lib/look.dart', one), isEmpty);
      expect(offences('lib/look.dart', two), [
        'lib/look.dart: a ButtonStyle built by hand 2 times, allowed 1',
      ]);
      expect(offences('lib/look.dart', '$one; Colors.red'), [
        'lib/look.dart: a colour literal',
      ]);
      expect(offences('lib/alphabet_decode_page.dart', 'ButtonStyle(x)'), [
        'lib/alphabet_decode_page.dart: a ButtonStyle built by hand',
      ]);
    },
  );

  test('GivenTheNamedExceptions_WhenScanned_ThenEachIsStillUsedAsNamed', () {
    // The complement: an exception no longer used, or used another number
    // of times than pinned, is an allowance the next change could use
    // unnoticed. Take it out, or pin the new count.
    final all = sources();

    expect(
      [
        for (final MapEntry(key: path, value: (reason: _, :may))
            in allowed.entries)
          if (!all.containsKey(path))
            '$path: no such file'
          else
            for (final MapEntry(key: what, value: times) in may.entries)
              if (count(all[path]!, what) == 0 ||
                  (times != null && count(all[path]!, what) != times))
                '$path: $what ${count(all[path]!, what)} times',
      ],
      isEmpty,
      reason: 'these exceptions are no longer used as named',
    );
    expect(allowed['lib/look.dart']!.may, {'a ButtonStyle built by hand': 1});
  });
}
