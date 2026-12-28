# Contributing

The repository lives at <https://git.techcraftsmen.net/artur-rios/chimera>:
clone it from there and open pull requests there.
[GitHub](https://github.com/artur-rios/chimera) is a read-only mirror, where only
the Windows and macOS jobs run.

```bash
git clone https://git.techcraftsmen.net/artur-rios/chimera.git
```

Install Flutter 3.50.1, Dart 3.14.0, Docker, and the native toolchain for the
platform you plan to change. Resolve the workspace with `flutter pub get`.

## Branches and pull requests

`develop` is the integration branch. Create lowercase `feature/<name>` or
`fix/<name>` branches from current `develop` and open their pull requests back
to `develop`. Production releases are unchanged `release/X.Y.Z` snapshots of
`develop` opened against `main`. Never add release-only commits to a release
branch.

Each use case uses one issue, one branch, and one pull request. Conventional
Commit subjects are required. Update `CHANGELOG.md` when a user or operator
would notice the change.

## Verification

Run these checks before opening a pull request:

```text
dart format --output=none --set-exit-if-changed apps packages test tests tool
dart analyze --fatal-infos
dart run melos run test:all
dart run tool/check_boundaries.dart
```

Container changes additionally require `tool/smoke_container.ps1` on Windows
or `sh tool/smoke_container.sh` on Linux. Packaging changes require both scripts'
dry runs and the release-sidecar tests.

Pull requests must pass `branch-policy` and the Jenkins checks of
[`yggdrasil.yml`](yggdrasil.yml): `analyze-and-test`, `browser-tests`,
`native-linux`, `container`, and `accessibility-performance`; `analyze-and-test`
also runs the Linux half of the .NET contract workflows. Each runs
`ci/<name>.sh` in a pinned image, which you can
run yourself from the repository's root. They must also pass the GitHub Actions
jobs that run on the mirror, which Jenkins copies onto the pull request: `Safari`,
`Native (windows)`, `Artifact cleanup (windows-latest)`,
`Generated NuGet library (windows-latest)`, `.NET project evaluation (windows-latest)`,
`Project version editing (windows-latest)`,
`.NET build, coverage and process lifecycle (windows-latest)`,
`Minimal library contracts (windows-latest)`, and
`Windows owned terminal lifecycle`. Renovate (`renovate.json`) proposes
dependency updates.

## The look

The GUI (`apps/chimera_gui`) is drawn by the design system
[Bifrost](https://github.com/artur-rios/bifrost). One rule keeps it so:
colours, type, shapes and button styles come from Bifrost through the theme,
and nothing of them is typed in a page. Take a colour from
`Theme.of(context)` or `BifrostColors.of(context)`, a size from
`BifrostSpace`, `BifrostRadius` or `BifrostSizes`, and code or data output
from `monoOf(context)`. `lib/look.dart` is the only place that names a look,
and only the exceptions it names. Two tests enforce this and fail with the
file and the pattern: `test/look_guard_test.dart` (no colour literal,
`styleFrom`, `ButtonStyle(`, `Theme(`, `ThemeData(` or `copyWith` of a theme
in `lib/`) and `test/page_pieces_guard_test.dart` (no hand-made border,
radius, decoration, text style, font weight, `Scaffold` or `AppBar` in a
page file). A look every app would need goes to Bifrost, not into a page.

Build a page from the shared pieces:

- `ToolPage` (`lib/tool_page.dart`): the frame of every tool page, its bar,
  title, inset, width cap and one scroll view.
- `ResultPanel` (`lib/result_panel.dart`): the panel around a page's result;
  the page keeps its own region, Keys and scroll box inside it.
- `StatusLine`, `FailureLine`, `WarningLine` and `MutedLine`
  (`lib/look.dart`): a status, a failure (glyph and colour), a warning
  (glyph and colour) and an explanation with no glyph. Use `StatusLine` when
  the same text can change kind while it is shown.
- `primaryActionStyle` and `tonalActionStyle` (`lib/look.dart`): the filled
  look for the `ElevatedButton` that is a page's one primary action, and the
  tonal look for the first action of a two-step page once the second shows.
- `monoOf`: the monospace style for a hash, a token, an identifier, a
  certificate or any other output that is code or data; prose stays in the
  text face.
- `oneLineSelection`: a dropdown's chosen value on one line, with an
  ellipsis, so that large text does not cut it.
- `FieldPair` (`lib/look.dart`): two short related fields side by side from
  the medium window class up when each one's widest value fits half the
  column, one under the other otherwise (the cipher pages' cipher and
  unsupported-symbol selectors).
- `HomeGrid`, `HomePanels` and `HomeHeading` (`lib/home_frame.dart`): home's
  grid of tools, its two preference panels and its heading with the brand
  mark.

The test helpers for the look are in `test/support/page_look.dart`
(`pumpLook`, `expectToolPage`, `expectInPanel`, `expectMono`,
`expectFailureLine`, `expectWarningLine`, `expectReachable`,
`expectTouchSize` and the rest); start a page's look test from them. One
trap: Flutter's tap-target guideline skips a control that the test window
cuts at its edge, so a control pushed out of the 800 x 600 window passes
without being measured. Run the guideline in a tall window (800 x 1200)
and assert with `expectWholeInView` that every control is whole in it, as
`test/widgets/generators_look_test.dart` does. Another: some taps of the
native integration tests (`integration_test/`) bring their control into view
first (`ensureVisible`), and the others tap where it is. The Windows job runs
them in a 1028 x 681 window (Linux's is 1280 x 720), so a page that grows can
push a control tapped without scrolling out of the window on Windows alone.
The table in `test/widgets/desktop_window_fit_test.dart` lists the pages
where such a tap sits low, and the test measures those controls at that size
in both languages. When an integration test starts tapping a control low on
another page without scrolling to it, add that page to the table: one
`_Flow` entry (how to open it, how to reach the tested state, what is
tapped).

Bifrost is pinned in `apps/chimera_gui/pubspec.yaml` (`bifrost_ui`, a git
dependency on its GitHub mirror). It is a commit of its 0.3.0 branch until
that version is tagged; then pin the tag `0.3.0` in `ref`. To move the pin,
change `ref`, run `flutter pub get` at the repository root (it rewrites
`pubspec.lock`, which is committed), and run the checks above and the GUI
tests: the contrast, tap-target and look tests catch what a new Bifrost
changes.

To see every state of the app, run the capture harness from
`apps/chimera_gui`:

```text
flutter test tool/screenshots/capture_test.dart --dart-define=SHOTS=after
flutter test tool/screenshots/capture_test.dart --dart-define=SHOTS=after --plain-name <state>
```

The pictures land in `build/screenshots/<SHOTS>/`, one per state, theme and
window size (`<state>_<light|dark>_<360|768|1440>.png`, and `small/` for
320 x 568 with text at twice its size). Next to them `overflows.txt` lists
every layout overflow, `exceptions.txt` anything else the app reported and
`offscreen.txt` every capture whose subject is outside its window; none
should exist after a change of look. `build/` is not committed. The harness
is outside `test/`, so no check runs it.

The icons (the web favicons and manifest icons, the Linux window icon, the
Windows `app_icon.ico` and the brand mark on home) are rendered in the
Bifrost repository, in `logos/chimera`. When Bifrost renders them again,
copy the files of `logos/chimera/dist/` to where the map `iconSources` in
`test/support/icon_fingerprints.dart` says (the same map
`test/platform_shells_test.dart` reads), then, from `apps/chimera_gui` with
Bifrost's checkout beside this repository, rewrite the fingerprints and
format the file:

```text
dart run test/support/icon_fingerprints.dart --write [<dist>]
dart format test/support/icon_fingerprints.dart
```

`<dist>` defaults to `../../../bifrost/logos/chimera/dist`; without
`--write` the command prints the table instead. A fingerprint is the length
and the 64-bit FNV-1a of a file, taken from Bifrost's `dist/`, and the table
also records the Bifrost commit it came from.

## Releases

Finalize the version and changelog on `develop`, cut `release/X.Y.Z`, and open
it against `main`. Yggdrasil owns promotion and, only after production approval,
merges and tags `vX.Y.Z`. Jenkins then builds the Linux packages
(`ci/release-build.sh`), has the mirror's `release-windows.yml` build the Windows
ones, validates the native portable packages, installers, SHA-256 sidecars, and
release metadata together (`ci/release-validate.sh`), and publishes the release
on the git server and on GitHub. Follow the complete
[publish-release runbook](docs/operations/publish-release.md); release branches
must pass `dart tool/validate_release_readiness.dart --version X.Y.Z`.
