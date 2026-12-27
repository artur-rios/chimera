import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The frame of a tool's page: its bar, with [title], and under it the
/// page's one scroll view, holding [child].
///
/// The bar is Bifrost's page bar ([bifrostPageBar]): the standard toolbar in
/// a compact window and the display toolbar from the medium class up, its
/// title on the page inset. The content starts at the same inset, under the
/// title, and is at most [maxWidth] wide, aligned to the start edge (Bifrost
/// `docs/layout.md`); above and below it is [BifrostSpace.s24].
///
/// [child] is the page's own column (its `FocusTraversalGroup` when it has
/// one), untouched: the frame adds no focusable, no semantics node and no
/// second scroll view, unless the page asks for [autofocus].
class ToolPage extends StatelessWidget {
  const ToolPage({
    required this.title,
    required this.child,
    this.maxWidth = 720,
    this.leading,
    this.autofocus = false,
    super.key,
  });

  /// The page's title, in the bar.
  final String title;

  /// The page's content.
  final Widget child;

  /// The widest the content gets: 720 unless the page keeps another cap
  /// (960, 800, 640, 520).
  final double maxWidth;

  /// A button before the title (the type-periodic page's home button).
  final Widget? leading;

  /// Whether the page takes the keyboard focus when it opens (the update
  /// page, as before the redesign): a focus node around the page's scroll
  /// view, focused at once, so that on the desktop an arrow key moves into
  /// the page without a Tab first. It is the one focusable the frame adds.
  final bool autofocus;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: bifrostPageBar(
      context,
      AppBar(title: Text(title), leading: leading),
    ),
    body: SafeArea(
      child: _focused(
        SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: context.bifrostPageInset,
            vertical: BifrostSpace.s24,
          ),
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _focused(Widget page) =>
      autofocus ? Focus(autofocus: true, child: page) : page;
}
