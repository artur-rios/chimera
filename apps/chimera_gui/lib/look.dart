import 'package:bifrost_ui/bifrost_ui.dart';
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
ButtonStyle primaryActionStyle(BuildContext context) =>
    const _FilledButtonLook().styleIn(context);

/// A `FilledButton` that is never put in the tree: it reads the two layers
/// a `FilledButton` resolves its look from, its theme's style and its
/// defaults, which only a button can read.
final class _FilledButtonLook extends FilledButton {
  const _FilledButtonLook() : super(onPressed: null, child: null);

  // The one named exception to the one rule (`test/look_guard_test.dart`):
  // a `ButtonStyle` built here, every property of which is the filled
  // button's own, read from the theme; no value is typed.
  ButtonStyle styleIn(BuildContext context) {
    final theme = themeStyleOf(context);
    final defaults = defaultStyleOf(context);

    // A property as a FilledButton resolves it in each state: its theme's
    // value for that state, else its default's.
    WidgetStateProperty<T?> filled<T>(
      WidgetStateProperty<T?>? Function(ButtonStyle? style) property,
    ) => WidgetStateProperty.resolveWith(
      (states) =>
          property(theme)?.resolve(states) ??
          property(defaults)?.resolve(states),
    );

    return ButtonStyle(
      textStyle: filled((s) => s?.textStyle),
      backgroundColor: filled((s) => s?.backgroundColor),
      foregroundColor: filled((s) => s?.foregroundColor),
      overlayColor: filled((s) => s?.overlayColor),
      shadowColor: filled((s) => s?.shadowColor),
      surfaceTintColor: filled((s) => s?.surfaceTintColor),
      elevation: filled((s) => s?.elevation),
      padding: filled((s) => s?.padding),
      minimumSize: filled((s) => s?.minimumSize),
      fixedSize: filled((s) => s?.fixedSize),
      maximumSize: filled((s) => s?.maximumSize),
      // As ButtonStyleButton resolves a FilledButton's icon: the theme's
      // icon colour, then the theme's foreground (Bifrost's disabled label
      // colour), then the defaults' icon and foreground colours.
      iconColor: WidgetStateProperty.resolveWith(
        (states) =>
            theme?.iconColor?.resolve(states) ??
            theme?.foregroundColor?.resolve(states) ??
            defaults.iconColor?.resolve(states) ??
            defaults.foregroundColor?.resolve(states),
      ),
      iconSize: filled((s) => s?.iconSize),
      side: filled((s) => s?.side),
      shape: filled((s) => s?.shape),
      mouseCursor: filled((s) => s?.mouseCursor),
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
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return _StatusLine(
      icon: Icons.error_outline,
      glyph: error,
      words: error,
      child: child,
    );
  }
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
  Widget build(BuildContext context) => _StatusLine(
    icon: Icons.warning_amber_outlined,
    glyph: BifrostColors.of(context).warning,
    words: Theme.of(context).colorScheme.onSurface,
    child: child,
  );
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

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.icon,
    required this.glyph,
    required this.words,
    required this.child,
  });

  final IconData icon;
  final Color glyph;
  final Color words;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // One body line high, so that it sits on the words' first line, and
      // scaled with the text, so that it still does at twice the size.
      ExcludeSemantics(
        child: Icon(
          icon,
          color: glyph,
          size: BifrostTypeScale.body.height,
          applyTextScaling: true,
        ),
      ),
      const SizedBox(width: BifrostSpace.s8),
      Expanded(
        child: DefaultTextStyle.merge(
          style: TextStyle(color: words),
          child: child,
        ),
      ),
    ],
  );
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
