import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// What assistive technology reads under the semantics node of [finder]:
/// each node's label, value, hint, tooltip, flags, actions and role, one
/// line per node, indented by depth, in the order the nodes are visited.
///
/// Leaves out where a node sits (its rect and transform), so that a tree
/// whose nodes only moved (a glyph drawn beside a text, a padding around
/// it) reads the same as before.
String semanticsSummary(WidgetTester tester, Finder finder) {
  final lines = <String>[];

  void visit(SemanticsNode node, int depth) {
    final data = node.getSemanticsData();
    lines.add(
      '${'  ' * depth}'
      'label="${data.label}" value="${data.value}" hint="${data.hint}" '
      'tooltip="${data.tooltip}" flags=${data.flagsCollection.toStrings()} '
      'actions=${data.actions} role=${data.role}',
    );
    node.visitChildren((child) {
      visit(child, depth + 1);
      return true;
    });
  }

  visit(tester.getSemantics(finder), 0);
  return lines.join('\n');
}
