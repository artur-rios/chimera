import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_gui/look.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:chimera_gui/tool_page.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// What a page drawn from the shared pieces (plan Tasks 4 to 8) shows, for
/// the look tests of the pages that are not pinned by their behaviour
/// tests: one helper per thing the recipe asks of every page.

/// Pumps [app] in a window of [size] with text at [textScale] and the
/// system in [brightness] (the theme follows the system), then settles.
Future<void> pumpLook(
  WidgetTester tester,
  Widget app, {
  Size size = const Size(768, 1024),
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

/// Brings [target] into view and taps it, then settles.
Future<void> tapInView(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// The page is a [ToolPage] with its one scroll view, its primary action
/// [submit] has the filled look (the accent behind its label), and its
/// first control [first] starts under the bar's title.
void expectToolPage(
  WidgetTester tester, {
  required Finder submit,
  required Finder first,
}) {
  final theme = Theme.of(tester.element(submit));
  final fill = tester
      .widget<Material>(
        find.descendant(of: submit, matching: find.byType(Material)).first,
      )
      .color;

  expect(find.byType(ToolPage), findsOneWidget);
  expect(find.byType(SingleChildScrollView), findsOneWidget);
  expect(fill, theme.colorScheme.primary, reason: 'the primary action');
  expect(
    tester.getTopLeft(first).dx,
    tester
        .getTopLeft(
          find
              .descendant(of: find.byType(AppBar), matching: find.byType(Text))
              .first,
        )
        .dx,
    reason: 'the content starts under the title',
  );
}

/// [output] sits in a [ResultPanel] inside the result region [region] (not
/// around it), and is set in the mono when [mono] is true, in the text face
/// otherwise.
void expectInPanel(
  WidgetTester tester, {
  required Finder region,
  required Finder output,
  bool mono = true,
}) {
  expect(
    find.ancestor(of: output, matching: find.byType(ResultPanel)),
    findsOneWidget,
  );
  expect(
    find.descendant(of: region, matching: find.byType(ResultPanel)),
    findsWidgets,
  );
  expect(
    find.ancestor(of: region, matching: find.byType(ResultPanel)),
    findsNothing,
    reason: 'the panel is inside the result region, not around it',
  );
  expectMono(tester, output, mono: mono);
}

/// [text] (a `SelectableText` or a `Text`) is set in the mono when [mono]
/// is true, in the text face otherwise.
void expectMono(WidgetTester tester, Finder text, {bool mono = true}) {
  final widget = tester.widget(text);
  final style = switch (widget) {
    SelectableText(:final style) => style,
    Text(:final style) => style,
    _ => throw StateError('not a text: $widget'),
  };
  if (mono) {
    expect(style?.fontFamily, BifrostTextStyles.mono.fontFamily);
  } else {
    expect(style?.fontFamily, isNot(BifrostTextStyles.mono.fontFamily));
  }
}

/// The first text of the result panel (its heading) is followed by
/// [BifrostSpace.s8] before [content].
void expectHeadingGap(WidgetTester tester, Finder content) {
  final heading = find
      .descendant(
        of: find.ancestor(of: content, matching: find.byType(ResultPanel)),
        matching: find.byType(Text),
      )
      .first;
  expect(
    tester.getTopLeft(content).dy - tester.getBottomLeft(heading).dy,
    BifrostSpace.s8,
  );
}

/// The [StatusLine]s drawing their child as [kind]: a [FailureLine] and a
/// [WarningLine] build one, and so does a status whose kind can change.
Finder statusLines(StatusKind kind) => find.byWidgetPredicate(
  (widget) => widget is StatusLine && widget.kind == kind,
);

/// The lines above [line] that draw it as a failure or a warning: none
/// when it is plain.
Finder markedLinesAbove(Finder line) => find.ancestor(
  of: line,
  matching: find.byWidgetPredicate(
    (widget) => widget is StatusLine && widget.kind != StatusKind.plain,
  ),
);

/// [line] (the page's own `Text`) is drawn as a failure (in a
/// [FailureLine], or a [StatusLine] of that kind), with no style of its
/// own.
void expectFailureLine(WidgetTester tester, Finder line) {
  expect(
    find.ancestor(of: line, matching: statusLines(StatusKind.failure)),
    findsOneWidget,
  );
  expect(tester.widget<Text>(line).style, isNull);
}

/// [line] (the page's own `Text`) is drawn as a warning (in a
/// [WarningLine], or a [StatusLine] of that kind), with no style of its
/// own.
void expectWarningLine(WidgetTester tester, Finder line) {
  expect(
    find.ancestor(of: line, matching: statusLines(StatusKind.warning)),
    findsOneWidget,
  );
  expect(tester.widget<Text>(line).style, isNull);
}

/// Each of [inputs] (a `TextField` or a form field, by name) is outlined by
/// the theme: its decoration's border is the theme's.
void expectThemeBorders(WidgetTester tester, Map<String, Finder> inputs) {
  for (final MapEntry(key: name, value: input) in inputs.entries) {
    final decorator = find
        .descendant(of: input, matching: find.byType(InputDecorator))
        .first;
    expect(
      tester.widget<InputDecorator>(decorator).decoration.border,
      Theme.of(tester.element(decorator)).inputDecorationTheme.border,
      reason: name,
    );
  }
}

/// [target] can be brought into view and nothing has overflowed.
Future<void> expectReachable(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();

  expect(target, findsOneWidget);
  expect(tester.takeException(), isNull);
}

/// [button] is at least 48 by 48 (a touch target, as the theme draws it).
void expectTouchSize(WidgetTester tester, Finder button, {String? reason}) {
  final size = tester.getSize(button);
  expect(size.width, greaterThanOrEqualTo(48), reason: reason);
  expect(size.height, greaterThanOrEqualTo(48), reason: reason);
}

/// Every target in [targets] lies whole inside the page's scroll view, under
/// its bar and inside the window: the tap-target guideline then measures each
/// one as drawn, neither skipping it nor measuring what an edge left of it.
///
/// The page is the [ToolPage] unless [frame] finds another (home's frame).
void expectWholeInView(
  WidgetTester tester,
  Map<String, Finder> targets, {
  Finder? frame,
}) {
  final window =
      Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
  final view = tester
      .getRect(
        find
            .descendant(
              of: frame ?? find.byType(ToolPage),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .intersect(window);
  for (final MapEntry(key: name, value: target) in targets.entries) {
    expect(target, findsOneWidget, reason: name);
    final rect = tester.getRect(target);
    expect(rect.top, greaterThanOrEqualTo(view.top), reason: name);
    expect(rect.bottom, lessThanOrEqualTo(view.bottom), reason: name);
    expect(rect.left, greaterThanOrEqualTo(view.left), reason: name);
    expect(rect.right, lessThanOrEqualTo(view.right), reason: name);
  }
}

/// [line] is a `Text.rich` that reads a label and then [value]: the value
/// (data a user copies) is drawn in the mono, the label in the text face
/// (the cron and date pages' "label: value" lines).
///
/// Both are read as drawn: each span's style merged onto the styles above
/// it in the `RichText` the `Text` builds, whose root is the
/// `DefaultTextStyle` in effect merged with the `Text`'s own style.
void expectMonoValue(WidgetTester tester, Finder line, String value) {
  final drawn = tester
      .widget<RichText>(
        find.descendant(of: line, matching: find.byType(RichText)),
      )
      .text;
  final runs = <(String, TextStyle)>[];
  void visit(InlineSpan span, TextStyle above) {
    final style = above.merge(span.style);
    if (span is TextSpan) {
      if (span.text case final text? when text.isNotEmpty) {
        runs.add((text, style));
      }
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, style);
      }
    }
  }

  visit(drawn, const TextStyle());
  final values = [
    for (final (text, style) in runs)
      if (text == value) style,
  ];
  final labels = [
    for (final (text, style) in runs)
      if (text != value) style,
  ];
  expect(values, hasLength(1), reason: 'the value is one span of its own');
  expect(values.single.fontFamily, BifrostTextStyles.mono.fontFamily);
  expect(labels, isNotEmpty, reason: 'the line has a label');
  for (final label in labels) {
    expect(label.fontFamily, isNotNull, reason: 'the label is drawn in a face');
    expect(
      label.fontFamily,
      isNot(BifrostTextStyles.mono.fontFamily),
      reason: 'the label is in the text face',
    );
  }
}

/// A description of the semantics under [node] that two trees can be
/// compared by: one line per node, indented by its depth, with its flags,
/// actions, label, value, hint, tooltip, role and size. Ids, positions
/// and transforms are left out, so the same widgets drawn elsewhere in a
/// window of the same size read the same.
String describeSemantics(SemanticsNode node) {
  final lines = <String>[];
  void visit(SemanticsNode node, int depth) {
    final data = node.getSemanticsData();
    final described = data
        .toString()
        .replaceFirst(RegExp(r'Rect\.fromLTRB\([^)]*\)(, )?'), '')
        .replaceFirst(RegExp(r'\[[^\]]*;[^\]]*\](, )?'), '');
    final size = node.rect.size;
    lines.add(
      '${'  ' * depth}$described '
      'size: ${size.width.toStringAsFixed(1)} x '
      '${size.height.toStringAsFixed(1)}',
    );
    node.visitChildren((child) {
      visit(child, depth + 1);
      return true;
    });
  }

  visit(node, 0);
  return lines.join('\n');
}

/// The first node under the window's root whose role is [role] (the
/// open menu of a dropdown is [SemanticsRole.menu]), or null.
SemanticsNode? findSemanticsByRole(WidgetTester tester, SemanticsRole role) {
  SemanticsNode? found;
  bool visit(SemanticsNode node) {
    if (node.getSemanticsData().role == role) {
      found = node;
      return false;
    }
    node.visitChildren(visit);
    return found == null;
  }

  for (final view in tester.binding.renderViews) {
    final root = view.owner?.semanticsOwner?.rootSemanticsNode;
    if (found == null && root != null) visit(root);
  }
  return found;
}
