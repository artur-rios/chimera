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
