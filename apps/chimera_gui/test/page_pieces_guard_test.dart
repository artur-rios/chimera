import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Chimera's own pieces, drawn once (plan
/// `docs/superpowers/plans/2026-12-26-bifrost-redesign.md`, Decision 5):
/// the page frame (`ToolPage`), the result panel (`ResultPanel`), the
/// failure and warning lines and the mono (`look.dart`), and the inputs the
/// theme draws. A page file builds none of them by hand: no explicit input
/// outline, no bordered or decorated box, no text style or weight of its
/// own, no `Scaffold` or `AppBar` of its own. Every page has moved onto
/// them (plan Tasks 4 to 8): no page is exempt, and what one keeps of its
/// own is a named exception, counted.
///
/// `test/look_guard_test.dart` guards Bifrost's one rule (no colour, button
/// style or theme of the app's own); this guard names what the pages
/// themselves repeat, which that rule's patterns do not.
void main() {
  /// A piece a page legitimately keeps of its own, each pattern with the
  /// number of times the file may match it, and why. Every other pattern
  /// stays forbidden in the file, and a named one matched another number of
  /// times is caught as anywhere else.
  const named = <String, ({String reason, Map<String, int> may})>{
    'lib/text_compare_page.dart': (
      reason:
          'a difference span is filled with its kind\'s container colour '
          'from the scheme (errorContainer for removed, primaryContainer '
          'for added, surfaceContainerHighest for unchanged), with its icon '
          'and words on it: one BoxDecoration, its corner on '
          'BifrostRadius.field; a result panel is not a span',
      may: {'a decorated box of its own': 1, 'a radius of its own': 1},
    ),
  };

  /// Files whose names end in `_page.dart` but that are not pages: the
  /// shared frame, where the `Scaffold` and the `AppBar` legitimately live.
  /// (Home's frame, `lib/home_frame.dart`, is not named like a page and is
  /// not scanned.)
  const shared = <String, String>{
    'lib/tool_page.dart': "the page frame every tool's page is drawn in",
  };

  /// What no page file may write, and why.
  final forbidden = <String, RegExp>{
    // The theme's input decoration draws the outline, its radius and its
    // colours; an explicit one keeps Material's.
    'an input outline of its own': RegExp(r'\bOutlineInputBorder\s*\('),
    // A result's border, radius and decoration are ResultPanel's: every
    // Border constructor (`Border(`, `Border.all(`, `Border.symmetric(`…;
    // not `BorderSide` or `BorderRadius`), every way to a rounded corner and
    // both kinds of decoration.
    'a border of its own': RegExp(r'\bBorder\s*(?:\.\s*\w+\s*)?\('),
    'a radius of its own': RegExp(r'\bBorderRadius\s*\.\s*circular\s*\('),
    'a corner radius of its own': RegExp(r'\bRadius\s*\.\s*circular\s*\('),
    'a rounded shape of its own': RegExp(r'\bRoundedRectangleBorder\s*\('),
    'a decorated box of its own': RegExp(r'\bBoxDecoration\s*\('),
    'a shape decoration of its own': RegExp(r'\bShapeDecoration\s*\('),
    // The same pieces as a dot shorthand (`borderRadius: .circular(8)`,
    // `border: .all(…)`, `fontWeight: .bold`): the context type names the
    // class, so the patterns above never see it. Not `alignment: .center`
    // or `padding: .all(8)`, which are no piece of the shared look.
    'a border, radius, shape, decoration or weight as a dot shorthand': RegExp(
      r'\b(?:border|borderRadius|shape|decoration|fontWeight|style)'
      r'\s*:\s*(?:const\s+)?\.\s*\w',
    ),
    // Words take their style from the theme, a failure or warning line, or
    // monoOf; not `DefaultTextStyle(` or a theme's `textTheme` slot.
    'a text style of its own': RegExp(r'\bTextStyle\s*\('),
    'a font weight of its own': RegExp(r'\bFontWeight\s*\.'),
    // The bar and the scroll view are ToolPage's.
    'a Scaffold of its own': RegExp(r'\bScaffold\s*\('),
    'an AppBar of its own': RegExp(r'\bAppBar\s*\('),
  };

  /// [source] with its comment lines taken out, as every scan reads a
  /// file: a comment that names a piece builds none.
  String withoutComments(String source) => const LineSplitter()
      .convert(source)
      .where((line) => !line.trimLeft().startsWith('//'))
      .join('\n');

  /// The page files (`lib/*_page.dart`, the shared frame aside, and
  /// `lib/router.dart`), by their path from the package's root with `/` on
  /// every platform, each with its comment lines taken out.
  Map<String, String> pages() => {
    for (final entity in Directory('lib').listSync())
      if (entity is File)
        if (entity.path.replaceAll(r'\', '/') case final path
            when (path.endsWith('_page.dart') && !shared.containsKey(path)) ||
                path == 'lib/router.dart')
          path: withoutComments(entity.readAsStringSync()),
  };

  List<String> matches(String source) => [
    for (final MapEntry(key: what, value: pattern) in forbidden.entries)
      if (pattern.hasMatch(source)) what,
  ];

  int count(String source, String what) =>
      forbidden[what]!.allMatches(source).length;

  /// What [source], the page file at [path], builds by hand that its named
  /// exceptions do not allow: every pattern it is not named for, and a named
  /// one matched another number of times than pinned.
  List<String> offences(String path, String source) {
    final may = named[path]?.may ?? const <String, int>{};
    return [
      for (final what in matches(source))
        if (!may.containsKey(what))
          '$path: $what'
        else if (count(source, what) != may[what])
          '$path: $what ${count(source, what)} times, allowed ${may[what]}',
    ];
  }

  const shorthandPiece =
      'a border, radius, shape, decoration or weight as a dot shorthand';

  test('GivenEachHandMadePiece_WhenItIsWritten_ThenAPatternCatchesIt', () {
    const samples = <(String, String)>[
      ('an input outline of its own', 'border: const OutlineInputBorder(),'),
      ('a border of its own', 'border: Border.all(color: outline),'),
      ('a border of its own', 'border: Border(top: BorderSide(color: c)),'),
      ('a border of its own', 'border: Border.symmetric(vertical: side),'),
      ('a border of its own', 'border: Border.fromBorderSide(side),'),
      ('a radius of its own', 'borderRadius: BorderRadius.circular(8),'),
      ('a corner radius of its own', 'BorderRadius.all(Radius.circular(8))'),
      ('a rounded shape of its own', 'shape: RoundedRectangleBorder(),'),
      ('a decorated box of its own', 'decoration: BoxDecoration(color: c),'),
      ('a shape decoration of its own', 'ShapeDecoration(shape: s, color: c)'),
      ('a text style of its own', 'style: TextStyle(color: error),'),
      ('a font weight of its own', 'fontWeight: FontWeight.bold,'),
      (shorthandPiece, 'borderRadius: .circular(8),'),
      (shorthandPiece, 'border: .all(color: outline),'),
      (shorthandPiece, 'fontWeight: .bold,'),
      (shorthandPiece, 'decoration: const .new(color: c),'),
      (shorthandPiece, 'shape: .new(),'),
      (shorthandPiece, 'style: .new(color: error),'),
      ('a Scaffold of its own', 'Widget build(BuildContext c) => Scaffold('),
      ('an AppBar of its own', 'appBar: AppBar(title: Text(title)),'),
    ];

    expect(
      [
        for (final (what, sample) in samples)
          if (!matches(sample).contains(what)) '$what: $sample',
      ],
      isEmpty,
      reason: 'no pattern catches these',
    );
    expect({for (final (what, _) in samples) what}, forbidden.keys.toSet());
  });

  test('GivenTheSharedPiecesInUse_WhenWritten_ThenNoPatternMatches', () {
    const samples = <String>[
      'ToolPage(title: _label(\'pageTitle\'), child: column)',
      'ResultPanel(child: result)',
      'FailureLine(child: Semantics(liveRegion: true, child: Text(e)))',
      'SelectableText(output, style: monoOf(context))',
      'DefaultTextStyle.merge(style: style, child: child)',
      'style: Theme.of(context).textTheme.titleMedium,',
      'ScaffoldMessenger.of(context).showSnackBar(bar)',
      'SliverAppBar.large(title: title)',
      'decoration: InputDecoration(labelText: label),',
      'side: BorderSide(color: c),',
      'BorderRadius.all(r)',
      'alignment: .center,',
      'padding: .all(8),',
      'margin: const .symmetric(horizontal: 8),',
      'crossAxisAlignment: .stretch,',
      'mainAxisSize: .min,',
      'borderRadius: BifrostRadius.all,',
      'shape: shape,',
    ];

    expect(
      {
        for (final sample in samples)
          if (matches(sample).isNotEmpty) sample: matches(sample),
      },
      isEmpty,
      reason: 'these are how a page is meant to be written',
    );
  });

  test('GivenThePageFiles_WhenScanned_ThenNoneBuildsAPieceByHandBeyondItsNamedExceptions', () {
    final all = pages();
    final offenders = [
      for (final MapEntry(key: path, value: source) in all.entries)
        ...offences(path, source),
    ];

    // Every page is scanned: the 52 tools' pages and home's router, the
    // frame aside. (A page added or removed changes this count: scan it.)
    expect(all, hasLength(53));
    expect(all, contains('lib/url_encode_page.dart'));
    expect(all, contains('lib/update_page.dart'));
    expect(all, contains('lib/router.dart'));
    expect(all, isNot(contains('lib/tool_page.dart')));
    expect(
      offenders,
      isEmpty,
      reason:
          'A page is drawn from the shared pieces (tool_page.dart, '
          'result_panel.dart, look.dart) and the theme. Use them, or name '
          'the exception here with its reason:\n${offenders.join('\n')}',
    );
  });

  test('GivenANamedException_WhenASecondUseOrAnotherPieceIsWritten_ThenTheScanCatchesIt', () {
    const path = 'lib/text_compare_page.dart';
    const one =
        'BoxDecoration(color: fill, '
        'borderRadius: BorderRadius.circular(BifrostRadius.field))';

    expect(offences(path, one), isEmpty);
    expect(offences(path, '$one; $one'), [
      '$path: a radius of its own 2 times, allowed 1',
      '$path: a decorated box of its own 2 times, allowed 1',
    ]);
    expect(offences(path, '$one; TextStyle(color: c)'), [
      '$path: a text style of its own',
    ]);
    expect(offences('lib/list_compare_page.dart', one), [
      'lib/list_compare_page.dart: a radius of its own',
      'lib/list_compare_page.dart: a decorated box of its own',
    ]);
  });

  test('GivenTheNamedExceptions_WhenScanned_ThenEachIsStillUsedAsNamed', () {
    // The complement: an exception no longer used, or used another number
    // of times than pinned, is an allowance the next change could use
    // unnoticed. Take it out, or pin the new count.
    final all = pages();

    expect(
      [
        for (final MapEntry(key: path, value: (reason: _, :may))
            in named.entries)
          if (!all.containsKey(path))
            '$path: no such page file'
          else
            for (final MapEntry(key: what, value: times) in may.entries)
              if (count(all[path]!, what) != times)
                '$path: $what ${count(all[path]!, what)} times',
      ],
      isEmpty,
      reason: 'these exceptions are no longer used as named',
    );
    expect(named.keys, ['lib/text_compare_page.dart']);
  });

  test('GivenAFrameNamedOnlyInComments_WhenScanned_ThenItBuildsNoFrame', () {
    // The frame's complement reads the frame as the page scan reads a
    // page: a comment that names `Scaffold(` and `AppBar(` builds nothing.
    const source =
        '// Was a Scaffold(appBar: AppBar(title: t)).\n'
        '/// Replaces a Scaffold( and an AppBar(.\n'
        'Widget build(BuildContext c) => frame;';

    expect(matches(withoutComments(source)), isEmpty);
    expect(
      matches(
        withoutComments('$source\nfinal s = Scaffold(appBar: AppBar());'),
      ),
      ['a Scaffold of its own', 'an AppBar of its own'],
    );
  });

  test('GivenTheSharedFrame_WhenScanned_ThenItStillExistsAndBuildsWhatItIsExcludedFor', () {
    // The complement of the frame's exclusion: the files left out of the
    // scan as shared pieces must still exist and still build the pieces
    // (the Scaffold and the AppBar) they are left out for; one that no
    // longer does is an exclusion the next change could use unnoticed.
    // Take it out, and the scan covers it again.
    expect(
      [
        for (final path in shared.keys)
          if (!File(path).existsSync())
            '$path: no such file'
          else if (matches(withoutComments(File(path).readAsStringSync()))
              case final built
              when !built.contains('a Scaffold of its own') ||
                  !built.contains('an AppBar of its own'))
            '$path: builds no frame',
      ],
      isEmpty,
      reason: 'remove these from the shared files',
    );
    expect(shared.keys, ['lib/tool_page.dart']);
  });
}
