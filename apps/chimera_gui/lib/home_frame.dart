import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The frame of home (`/`): no bar (home has none: it is the app's only
/// navigation and carries its own heading), and under the window's safe
/// area home's one scroll view, holding [child].
///
/// The content starts at the page inset (`context.bifrostPageInset`) and is
/// at most [BifrostSizes.listMax] wide, aligned to the start edge (Bifrost
/// `docs/layout.md`: a list's column is capped and not centred); above and
/// below it is [BifrostSpace.s40].
///
/// Around the scroll view is home's own `Focus`, which takes the keyboard
/// when home opens, so that the first Tab reaches the first tool, as
/// before the redesign. The frame adds no other focusable and no semantics
/// node.
class HomeFrame extends StatelessWidget {
  const HomeFrame({required this.child, super.key});

  /// Home's content: its heading, its tools and its preference panels.
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Focus(
        autofocus: true,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: context.bifrostPageInset,
            vertical: BifrostSpace.s40,
          ),
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: BifrostSizes.listMax),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Home's tools in rows of equal cells, in the order of [children], row by
/// row, so that reading order (and with it Tab) follows that order at
/// every width.
///
/// The columns follow the window class ([columnsFor]): one in a compact
/// window, two in a medium one, three in an expanded one and four in a wide
/// one. Every child fills its cell's width, and the cells of a row are as
/// high as its highest (a label that wraps grows its row together).
///
/// Every child is built at all times: the grid is neither lazy nor
/// scrollable itself, and sits in the page's scroll view.
class HomeGrid extends StatelessWidget {
  const HomeGrid({required this.children, super.key});

  /// The space between two columns and between two rows.
  static const double gap = BifrostSpace.s12;

  /// The tools, in the order they are read.
  final List<Widget> children;

  /// The number of columns in a window of [windowClass].
  static int columnsFor(BifrostWindowClass windowClass) =>
      switch (windowClass) {
        BifrostWindowClass.compact => 1,
        BifrostWindowClass.medium => 2,
        BifrostWindowClass.expanded => 3,
        BifrostWindowClass.wide => 4,
      };

  @override
  Widget build(BuildContext context) {
    final columns = columnsFor(context.bifrostWindowClass);
    final rows = (children.length / columns).ceil();

    Widget row(int start) {
      if (columns == 1) return children[start];
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var column = 0; column < columns; column++) ...[
              if (column > 0) const SizedBox(width: gap),
              Expanded(
                child: start + column < children.length
                    ? children[start + column]
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < rows; index++) ...[
          if (index > 0) const SizedBox(height: gap),
          row(index * columns),
        ],
      ],
    );
  }
}

/// Home's two preference panels: side by side and equally wide from a
/// window [sideBySideFrom] wide, [first] at the start; one above the other
/// below it, [first] on top. Each is at most [panelMaxWidth] wide.
///
/// Each panel is its own focus traversal group, so that Tab visits all of
/// [first]'s controls before [second]'s in both layouts (side by side,
/// reading order alone would alternate between their rows).
class HomePanels extends StatelessWidget {
  const HomePanels({
    required this.first,
    required this.second,
    required this.panelMaxWidth,
    super.key,
  });

  /// The narrowest window in which the panels stand side by side.
  static const double sideBySideFrom = 768;

  /// The space between the two panels.
  static const double gap = BifrostSpace.s16;

  /// The panel at the start, or on top.
  final Widget first;

  /// The other panel.
  final Widget second;

  /// The widest a panel gets.
  final double panelMaxWidth;

  @override
  Widget build(BuildContext context) {
    final a = FocusTraversalGroup(child: first);
    final b = FocusTraversalGroup(child: second);

    // Aligned, so that a parent that stretches its children does not
    // stretch the panels past their cap.
    if (MediaQuery.sizeOf(context).width >= sideBySideFrom) {
      return Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 2 * panelMaxWidth + gap),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              const SizedBox(width: gap),
              Expanded(child: b),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: AlignmentDirectional.topStart,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: panelMaxWidth),
            child: a,
          ),
          const SizedBox(height: gap),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: panelMaxWidth),
            child: b,
          ),
        ],
      ),
    );
  }
}
