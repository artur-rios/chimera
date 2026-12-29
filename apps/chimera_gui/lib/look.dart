import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// The look of a page's primary action (its submit or generate button):
/// Bifrost's filled button, for the `ElevatedButton` the page keeps.
///
/// A page's primary action stays an `ElevatedButton` (its tests cast it as
/// one), and the theme's `ElevatedButton` is Bifrost's tonal button, which
/// home's buttons take. This style is the filled button's, read from the
/// theme above [context] in every state (enabled, disabled, hovered,
/// focused, pressed): nothing in it is typed here.
///
/// The theme's filled-button style alone is not enough. It leaves the
/// enabled fill and label to `FilledButton`'s own defaults (the accent and
/// the colour on it), and leaves the overlay, the shadow, the tint and the
/// icon colour to them too; an `ElevatedButton` given that style alone would
/// fill those from the `ElevatedButton` theme and defaults instead (the
/// tonal fill, the text colour, an accent overlay invisible on the accent).
/// So each property resolves, state by state, as a `FilledButton` resolves
/// it: the filled-button theme first, then `FilledButton`'s defaults.
ButtonStyle primaryActionStyle(BuildContext context) => _resolvedStyle(
  const _FilledButtonLook().themeStyleOf(context),
  const _FilledButtonLook().defaultStyleOf(context),
);

/// The look of a two-step page's first action once its follow-up is shown
/// (one primary action per view): the theme's tonal `ElevatedButton`,
/// for the `FilledButton` the page keeps (the clean page's preview, while
/// its delete button is the primary under it). Read from the theme above
/// [context] in every state, as [primaryActionStyle] is: the
/// elevated-button theme first, then `ElevatedButton`'s defaults.
ButtonStyle tonalActionStyle(BuildContext context) => _resolvedStyle(
  const _ElevatedButtonLook().themeStyleOf(context),
  const _ElevatedButtonLook().defaultStyleOf(context),
);

/// A `FilledButton` that is never put in the tree: it reads the two layers
/// a `FilledButton` resolves its look from, its theme's style and its
/// defaults, which only a button can read.
final class _FilledButtonLook extends FilledButton {
  const _FilledButtonLook() : super(onPressed: null, child: null);
}

/// An `ElevatedButton` that is never put in the tree, for the same reason.
final class _ElevatedButtonLook extends ElevatedButton {
  const _ElevatedButtonLook() : super(onPressed: null, child: null);
}

// The one named exception to the one rule (`test/look_guard_test.dart`): a
// `ButtonStyle` built here, every property of which is one kind of button's
// own, read from the theme; no value is typed.
ButtonStyle _resolvedStyle(ButtonStyle? theme, ButtonStyle defaults) {
  // A property as the button resolves it in each state: its theme's value
  // for that state, else its default's.
  WidgetStateProperty<T?> resolved<T>(
    WidgetStateProperty<T?>? Function(ButtonStyle? style) property,
  ) => WidgetStateProperty.resolveWith(
    (states) =>
        property(theme)?.resolve(states) ?? property(defaults)?.resolve(states),
  );

  return ButtonStyle(
    textStyle: resolved((s) => s?.textStyle),
    backgroundColor: resolved((s) => s?.backgroundColor),
    foregroundColor: resolved((s) => s?.foregroundColor),
    overlayColor: resolved((s) => s?.overlayColor),
    shadowColor: resolved((s) => s?.shadowColor),
    surfaceTintColor: resolved((s) => s?.surfaceTintColor),
    elevation: resolved((s) => s?.elevation),
    padding: resolved((s) => s?.padding),
    minimumSize: resolved((s) => s?.minimumSize),
    fixedSize: resolved((s) => s?.fixedSize),
    maximumSize: resolved((s) => s?.maximumSize),
    // As ButtonStyleButton resolves a button's icon: the theme's icon
    // colour, then the theme's foreground (Bifrost's disabled label colour),
    // then the defaults' icon and foreground colours.
    iconColor: WidgetStateProperty.resolveWith(
      (states) =>
          theme?.iconColor?.resolve(states) ??
          theme?.foregroundColor?.resolve(states) ??
          defaults.iconColor?.resolve(states) ??
          defaults.foregroundColor?.resolve(states),
    ),
    iconSize: resolved((s) => s?.iconSize),
    side: resolved((s) => s?.side),
    shape: resolved((s) => s?.shape),
    mouseCursor: resolved((s) => s?.mouseCursor),
    iconAlignment: theme?.iconAlignment ?? defaults.iconAlignment,
    visualDensity: theme?.visualDensity ?? defaults.visualDensity,
    tapTargetSize: theme?.tapTargetSize ?? defaults.tapTargetSize,
    animationDuration: theme?.animationDuration ?? defaults.animationDuration,
    enableFeedback: theme?.enableFeedback ?? defaults.enableFeedback,
    alignment: theme?.alignment ?? defaults.alignment,
    splashFactory: theme?.splashFactory ?? defaults.splashFactory,
    backgroundBuilder: theme?.backgroundBuilder ?? defaults.backgroundBuilder,
    foregroundBuilder: theme?.foregroundBuilder ?? defaults.foregroundBuilder,
  );
}

/// A failure under a page's action or in its result: the error glyph,
/// excluded from semantics, beside [child], whose words take the error
/// colour.
///
/// [child] is the page's own `Text`, or the `Semantics` around it, with its
/// Key and its live region as they were: the line adds no semantics node,
/// so what assistive technology reads is [child]'s alone.
class FailureLine extends StatelessWidget {
  const FailureLine({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      StatusLine(kind: StatusKind.failure, child: child);
}

/// A warning on a page (a weak algorithm, a token that is not verified):
/// the warning glyph, excluded from semantics, in the theme's warning
/// colour, beside [child], whose words take the text colour.
///
/// As [FailureLine], it adds no semantics node: [child] keeps its own.
class WarningLine extends StatelessWidget {
  const WarningLine({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      StatusLine(kind: StatusKind.warning, child: child);
}

/// An explanation that stands in for what a page cannot do here (a native
/// tool opened on the web): [child]'s words in the theme's muted colour,
/// with no glyph, since it reports no failure of the person's.
///
/// As [FailureLine], it adds no semantics node: [child] keeps its own.
class MutedLine extends StatelessWidget {
  const MutedLine({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: TextStyle(color: BifrostColors.of(context).muted),
    child: child,
  );
}

/// What a [StatusLine] reports, which decides its look alone.
enum StatusKind {
  /// Progress or an outcome the person wanted (running, succeeded,
  /// cancelled, saving, saved): the words as they are, with no glyph.
  plain,

  /// A failure: the error glyph, the words in the error colour.
  failure,

  /// A warning: the warning glyph in the theme's warning colour, the words
  /// in the text colour.
  warning,
}

/// A status whose [kind] can change while it is shown (a run that ends in
/// a failure, a preference that could not be saved): [child] drawn as a
/// [FailureLine], a [WarningLine] or plain, by [kind].
///
/// It always builds the same widgets around [child], whatever the kind:
/// a change of kind changes the glyph, the gap and the colour, never
/// [child]'s element, so its live region keeps its semantics node and
/// assistive technology reads the new words as an update of the same
/// line. A plain line draws no glyph and no gap: it takes
/// exactly the room [child] takes alone. As [FailureLine], it adds no
/// semantics node.
class StatusLine extends StatelessWidget {
  const StatusLine({required this.kind, required this.child, super.key});

  final StatusKind kind;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final (IconData? icon, Color? glyph, Color? words) = switch (kind) {
      StatusKind.plain => (null, null, null),
      StatusKind.failure => (
        Icons.error_outline,
        Theme.of(context).colorScheme.error,
        Theme.of(context).colorScheme.error,
      ),
      StatusKind.warning => (
        Icons.warning_amber_outlined,
        BifrostColors.of(context).warning,
        Theme.of(context).colorScheme.onSurface,
      ),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // One body line high, so that it sits on the words' first line, and
        // scaled with the text, so that it still does at twice the size.
        ExcludeSemantics(
          child: icon == null
              ? const SizedBox.shrink()
              : Icon(
                  icon,
                  color: glyph,
                  size: BifrostTypeScale.body.height,
                  applyTextScaling: true,
                ),
        ),
        SizedBox(width: icon == null ? 0 : BifrostSpace.s8),
        Expanded(
          child: DefaultTextStyle.merge(
            style: words == null ? null : TextStyle(color: words),
            child: child,
          ),
        ),
      ],
    );
  }
}

/// Bifrost's mono, for output that is code or data (a hash, a UUID, an
/// encoded URL), in the ambient colour, falling back to the same families
/// as the theme's own text: Bifrost's mono, then the app's (on the web
/// Roboto and the bundled emoji, so a typed emoji in a result is drawn
/// without a font request).
///
/// `BifrostTextStyles.mono` is built outside any theme and falls back to
/// the mono alone; the theme's text styles carry the app's families after
/// it (`chimeraFontFallbackFor`), so this reads them from the theme above
/// [context]: the mono then falls back exactly as the theme's text does,
/// with no second list to keep in step. Under `ChimeraTheme` that is
/// `[...?BifrostTextStyles.mono.fontFamilyFallback, ...chimeraFontFallback]`.
/// Under any other theme (a test's bare `MaterialApp`) it is that theme's
/// `bodyMedium` fallback when it has one, and the mono's own when it has
/// none.
TextStyle monoOf(BuildContext context) => BifrostTextStyles.mono.copyWith(
  fontFamilyFallback: Theme.of(context)
      .textTheme
      .bodyMedium
      ?.fontFamilyFallback,
);

/// A dropdown's `selectedItemBuilder` for its [items]: the chosen value
/// drawn as its item is, on one line, ending in an ellipsis when it does
/// not fit the field (at 320 px with text at twice its size, "Debug and
/// Release" was cut to "Debug and" with no sign of the rest). The menu
/// still draws [items] as they are: whole, wrapping when they must.
///
/// Bifrost's theme sizes and outlines the field and leaves the value's
/// lines to the item, and a dropdown draws its value in a box one line
/// high: a value that wraps is cut there.
///
/// Each value is what a [DropdownMenuItem] builds around its child (a box
/// at least [kMinInteractiveDimension] high aligning it as the item does)
/// without the item's `Semantics(button: true)`: a dropdown given a
/// `selectedItemBuilder` marks its own node a button, so a value that was
/// a button too split the field into two buttons, the inner one carrying
/// the name. Built this way the field reads exactly as it does with no
/// builder: one button named by its label and its value.
DropdownButtonBuilder oneLineSelection<T>(List<DropdownMenuItem<T>> items) =>
    (context) => [
      for (final item in items)
        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: Align(
            alignment: item.alignment,
            child: DefaultTextStyle.merge(
              softWrap: false,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: item.child,
            ),
          ),
        ),
    ];

/// Two short related fields of a form (a cipher and what to do with the
/// symbols it does not know): side by side when they fit, one under the
/// other when they do not (Bifrost `docs/layout.md`: "Two short related
/// fields may share a row from medium up").
///
/// They share the row from the medium window class up, when each field's
/// natural width (what a dropdown reports from its widest value, in the
/// language and at the text size shown) fits half the column less half of
/// [BifrostSpace.s8]; each then takes that half, [first] at the start, with
/// [BifrostSpace.s8] between them. Otherwise each takes the column's whole
/// width, [first] above, [BifrostSpace.s8] apart: the stacked form a page
/// draws without the pair. The choice is made at every layout, so a field
/// whose value grows stacks the pair again rather than cutting its value.
///
/// The fields keep their own Keys, semantics and focus order: the pair adds
/// no semantics node and no focusable, keeps the same elements whichever
/// way it lays them out, and puts [first] before [second] either way, as a
/// column does.
///
/// Both fields must answer intrinsic-width queries: a `LayoutBuilder` does not.
class FieldPair extends StatelessWidget {
  const FieldPair({required this.first, required this.second, super.key});

  /// The first field, at the start of the row or on top.
  final Widget first;

  /// The second field, after [first].
  final Widget second;

  @override
  Widget build(BuildContext context) => _FieldPairLayout(
    shareRow: context.bifrostWindowClass != BifrostWindowClass.compact,
    textDirection: Directionality.of(context),
    children: [first, second],
  );
}

class _FieldPairLayout extends MultiChildRenderObjectWidget {
  const _FieldPairLayout({
    required this.shareRow,
    required this.textDirection,
    required super.children,
  });

  final bool shareRow;
  final TextDirection textDirection;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFieldPair(shareRow, textDirection);

  @override
  void updateRenderObject(BuildContext context, _RenderFieldPair renderObject) {
    renderObject
      ..shareRow = shareRow
      ..textDirection = textDirection;
  }
}

class _FieldPairParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderFieldPair extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FieldPairParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FieldPairParentData> {
  _RenderFieldPair(this._shareRow, this._textDirection);

  static const double _gap = BifrostSpace.s8;

  bool _shareRow;
  set shareRow(bool value) {
    if (value == _shareRow) return;
    _shareRow = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  List<RenderBox> get _fields => getChildrenAsList();

  /// Whether the fields share a row in a column [width] wide.
  bool _inRow(double width) {
    if (!_shareRow || !width.isFinite) return false;
    final half = (width - _gap) / 2;
    return _fields.every(
      (field) => field.getMaxIntrinsicWidth(double.infinity) <= half,
    );
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FieldPairParentData) {
      child.parentData = _FieldPairParentData();
    }
  }

  Size _layout(BoxConstraints constraints, {required bool dry}) {
    final width = constraints.maxWidth;
    final inRow = _inRow(width);
    final fieldWidth = inRow ? (width - _gap) / 2 : width;
    final fieldConstraints = BoxConstraints.tightFor(width: fieldWidth);
    final fields = _fields;
    var height = 0.0;
    for (final (index, field) in fields.indexed) {
      final size = dry
          ? field.getDryLayout(fieldConstraints)
          : (field..layout(fieldConstraints, parentUsesSize: true)).size;
      if (!dry) {
        final start = inRow ? index * (fieldWidth + _gap) : 0.0;
        (field.parentData! as _FieldPairParentData).offset = Offset(
          _textDirection == TextDirection.ltr
              ? start
              : width - start - fieldWidth,
          inRow ? 0 : height + (index == 0 ? 0 : _gap),
        );
      }
      height = inRow
          ? (size.height > height ? size.height : height)
          : height + (index == 0 ? 0 : _gap) + size.height;
    }
    return constraints.constrain(Size(width, height));
  }

  @override
  void performLayout() {
    size = _layout(constraints, dry: false);
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      _layout(constraints, dry: true);

  @override
  double computeMinIntrinsicWidth(double height) =>
      _fields.fold(0, (widest, field) {
        final width = field.getMinIntrinsicWidth(height);
        return width > widest ? width : widest;
      });

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _fields.fold(0, (widest, field) {
        final width = field.getMaxIntrinsicWidth(height);
        return width > widest ? width : widest;
      });

  double _height(double width, double Function(RenderBox, double) of) {
    final fields = _fields;
    if (_inRow(width)) {
      final half = (width - _gap) / 2;
      return fields.fold(0, (tallest, field) {
        final height = of(field, half);
        return height > tallest ? height : tallest;
      });
    }
    return fields.fold<double>(0, (sum, field) => sum + of(field, width)) +
        _gap * (fields.length - 1);
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height(width, (field, width) => field.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height(width, (field, width) => field.getMaxIntrinsicHeight(width));

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
