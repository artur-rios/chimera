import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The surface a tool's result is drawn on, and home's two preference
/// panels (Chimera's one panel, so that its look is decided once): the
/// card's tone (Bifrost's surface ladder: `raised` in light, `surface` in
/// dark, a step from the page), a one-pixel edge in the outline colour (the
/// lightest of the scheme's edges that stands 3:1 from the page in both
/// themes, so the region is told apart by more than its tone), the card's
/// radius and [BifrostSpace.s16] inside the edge.
///
/// It wraps the page's own result (or a panel's column): the `Semantics`
/// region, its Keys and its scroll box stay the page's, and the panel adds
/// no semantics node. The panel does not scroll (a long result keeps its own
/// scroll box inside it). It paints an opaque fill, so a child that draws
/// ink (a `ListTile`, an `InkWell`) needs its own `Material` inside.
class ResultPanel extends StatelessWidget {
  const ResultPanel({required this.child, super.key});

  /// The result.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(BifrostSpace.s16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow,
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(BifrostRadius.card),
      ),
      child: child,
    );
  }
}
