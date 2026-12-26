import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// The families Chimera's text falls back to after Bifrost's own, on the
/// platform the app runs on: see [chimeraFontFallbackFor].
List<String> get chimeraFontFallback => chimeraFontFallbackFor(web: kIsWeb);

/// The families Chimera's text falls back to after Bifrost's own, used
/// exactly as given.
///
/// On the web, Roboto and the bundled `Noto Color Emoji`: both load before
/// the app starts, so typed emoji are drawn without a font request, and
/// Roboto keeps covering what it covered before Bifrost. Native platforms
/// add none and keep their system's fallback.
List<String> chimeraFontFallbackFor({required bool web}) =>
    web ? const <String>['Roboto', 'Noto Color Emoji'] : const <String>[];

/// Chimera's light and dark themes: Bifrost's, in Chimera's accent, with
/// Chimera's fallback families.
///
/// Controls keep their touch height (48 px) on every platform, the desktop
/// included, where Bifrost would size them for a mouse (44 px): Chimera's
/// accessibility review promises every control at least 48 by 48.
abstract final class ChimeraTheme {
  /// The light theme; [web] chooses the fallback families, and is the
  /// platform's own unless a test asks for the other one.
  static ThemeData light({bool web = kIsWeb}) => BifrostTheme.light(
    accent: BifrostAccents.chimera,
    touchTargets: true,
    fontFamilyFallback: chimeraFontFallbackFor(web: web),
  );

  /// The dark theme; [web] as in [light].
  static ThemeData dark({bool web = kIsWeb}) => BifrostTheme.dark(
    accent: BifrostAccents.chimera,
    touchTargets: true,
    fontFamilyFallback: chimeraFontFallbackFor(web: web),
  );
}
