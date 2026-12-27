import 'dart:math' as math;

import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:flutter/rendering.dart';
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

/// Home's heading block: the brand mark, [name] and [description].
///
/// The mark is [BifrostSpace.s32] square (Bifrost's tile for Chimera, which
/// reads the same on a light and a dark page). Where the name fits on one
/// line beside it, the mark stands at the start of the block, centred on the
/// name's first line, [BifrostSpace.s12] before the text, and the text (name
/// over description) starts after it. Where it does not, the mark stands
/// above the name, [BifrostSpace.s12] over it, and the name and the
/// description start at the block's own start edge: the name is never broken
/// to make room for the mark.
///
/// Whether the name fits is measured, not decided by a width: it is laid out
/// on one line with the style it is drawn in, the ambient text scale, text
/// direction and locale, against the width left beside the mark.
///
/// The name and the description keep their place in the tree (a global key
/// carries each between the two arrangements), so a change of text scale
/// does not rebuild their nodes. The mark is out of semantics and out of the
/// focus order: the name says it.
class HomeHeading extends StatefulWidget {
  const HomeHeading({
    required this.name,
    required this.nameText,
    required this.nameStyle,
    required this.description,
    super.key,
  });

  /// The name, already carrying its header semantics, set in [nameStyle].
  final Widget name;

  /// The text [name] shows, which is measured.
  final String nameText;

  /// The style [name] is drawn in.
  final TextStyle? nameStyle;

  /// The description, under the name.
  final Widget description;

  @override
  State<HomeHeading> createState() => _HomeHeadingState();
}

class _HomeHeadingState extends State<HomeHeading> {
  final GlobalKey _nameKey = GlobalKey();
  final GlobalKey _descriptionKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    // The style Text draws with (Text.build): the ambient style merged with
    // the name's own, and the bold weight when the system asks for it.
    var style = DefaultTextStyle.of(context).style.merge(widget.nameStyle);
    if (MediaQuery.boldTextOf(context)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final firstLine = scaler.scale(style.fontSize ?? 0) * (style.height ?? 1);

    final painter = TextPainter(
      text: TextSpan(text: widget.nameText, style: style),
      textDirection: Directionality.of(context),
      locale: Localizations.maybeLocaleOf(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final nameWidth = painter.width;
    painter.dispose();

    final name = KeyedSubtree(key: _nameKey, child: widget.name);
    final description = KeyedSubtree(
      key: _descriptionKey,
      child: widget.description,
    );
    const mark = Image(
      key: Key('home-mark'),
      image: AssetImage('assets/brand/mark.png'),
      width: BifrostSpace.s32,
      height: BifrostSpace.s32,
      // The name says it.
      excludeFromSemantics: true,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final beside =
            constraints.maxWidth - BifrostSpace.s32 - BifrostSpace.s12;
        if (nameWidth <= beside) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                height: math.max(firstLine, BifrostSpace.s32),
                child: const Center(child: mark),
              ),
              const SizedBox(width: BifrostSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    name,
                    const SizedBox(height: BifrostSpace.s8),
                    description,
                  ],
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            mark,
            const SizedBox(height: BifrostSpace.s12),
            name,
            const SizedBox(height: BifrostSpace.s8),
            description,
          ],
        );
      },
    );
  }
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

/// Home's two preference panels: side by side, equally wide and equally
/// tall from a window [sideBySideFrom] wide, [first] at the start; one above
/// the other below it, [first] on top. Each is at most [panelMaxWidth] wide.
/// They are [gap] apart, the grid's gap, so that side by side they stand on
/// the two-column grid's columns.
///
/// The edge is the window's width itself: 768 is not one of Bifrost's
/// window classes (a medium window from 600 has no room for two panels).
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

  /// The space between the two panels: the grid's.
  static const double gap = HomeGrid.gap;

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
          child: _EqualPair(gap: gap, children: [a, b]),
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

/// Two children side by side, [gap] apart, equally wide and both as tall as
/// the taller one: each is laid out at its own height, then the shorter is
/// laid out again at least as tall as the taller.
///
/// Neither child is ever given a tight height: a child laid out with tight
/// constraints is a relayout boundary, so content that later grew inside
/// it (a status line under a choice) would be laid out again in the old
/// height, and overflow, without the pair being measured again. With a
/// minimum height only, the child's growth lays the pair out again, and the
/// other child is evened up.
///
/// Not an `IntrinsicHeight` around a `Row`: a vertical `SegmentedButton`
/// reports the height of one segment as its intrinsic height, not of all of
/// them, so the panel holding one would be given too little room.
class _EqualPair extends MultiChildRenderObjectWidget {
  const _EqualPair({required this.gap, required super.children});

  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEqualPair(gap, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, _RenderEqualPair renderObject) {
    renderObject
      ..gap = gap
      ..textDirection = Directionality.of(context);
  }
}

class _EqualPairParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEqualPair extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _EqualPairParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _EqualPairParentData> {
  _RenderEqualPair(this._gap, this._textDirection);

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _EqualPairParentData) {
      child.parentData = _EqualPairParentData();
    }
  }

  List<RenderBox> get _children => getChildrenAsList();

  double _childWidth(double width) =>
      ((width - _gap * (childCount - 1)) / childCount).clamp(0, width);

  /// Asserts what laying out divides by: a bounded width, and children.
  void _assertDivisible(BoxConstraints constraints) {
    assert(
      constraints.hasBoundedWidth,
      'an equal pair needs a bounded width to divide',
    );
    assert(childCount > 0, 'an equal pair needs children to divide among');
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _children.fold(0.0, (sum, c) => sum + c.getMinIntrinsicWidth(height)) +
      _gap * (childCount - 1);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _children.fold(0.0, (sum, c) => sum + c.getMaxIntrinsicWidth(height)) +
      _gap * (childCount - 1);

  @override
  double computeMinIntrinsicHeight(double width) => _children.fold(
    0.0,
    (most, c) => math.max(most, c.getMinIntrinsicHeight(_childWidth(width))),
  );

  @override
  double computeMaxIntrinsicHeight(double width) => _children.fold(
    0.0,
    (most, c) => math.max(most, c.getMaxIntrinsicHeight(_childWidth(width))),
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    _assertDivisible(constraints);
    final width = _childWidth(constraints.maxWidth);
    final height = _children.fold(
      0.0,
      (most, c) => math.max(
        most,
        c.getDryLayout(BoxConstraints.tightFor(width: width)).height,
      ),
    );
    return constraints.constrain(Size(constraints.maxWidth, height));
  }

  @override
  void performLayout() {
    _assertDivisible(constraints);
    final children = _children;
    final width = _childWidth(constraints.maxWidth);
    var height = 0.0;
    for (final child in children) {
      child.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
      height = math.max(height, child.size.height);
    }
    // Even up: a child shorter than the tallest is laid out again with the
    // tallest's height as its minimum, until none is shorter (a child that
    // answers taller than its minimum raises the bar for the other).
    var even = false;
    while (!even) {
      even = true;
      for (final child in children) {
        if (child.size.height < height) {
          child.layout(
            BoxConstraints(minWidth: width, maxWidth: width, minHeight: height),
            parentUsesSize: true,
          );
          if (child.size.height > height) {
            height = child.size.height;
            even = false;
          }
        }
      }
    }
    var x = 0.0;
    for (final child in children) {
      final data = child.parentData! as _EqualPairParentData;
      data.offset = Offset(
        _textDirection == TextDirection.ltr
            ? x
            : constraints.maxWidth - x - width,
        0,
      );
      x += width + _gap;
    }
    size = constraints.constrain(Size(constraints.maxWidth, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
