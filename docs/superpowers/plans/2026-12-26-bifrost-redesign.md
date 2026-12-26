# Chimera on Bifrost Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild the look, logo and icons of Chimera's GUI (`apps/chimera_gui`: web, Linux, Windows) on Bifrost without changing a flow, a text or a Key, add the System choice to its theme switch, and end with a pull request that shows before and after.

**Architecture:** `chimera_gui` takes `bifrost_ui` as a git dependency. `ChimeraApp` returns Bifrost's themes with Chimera's accent (`BifrostAccents.chimera`) and its own fallback fonts (Roboto and the bundled emoji on the web). There is no shell: `/` stays the one way to a tool, restyled as a grid of the same 52 buttons, and each of the 52 pages keeps its own `Scaffold`, its bar drawn by `bifrostPageBar`. What repeats on every page (the page frame, the result panel, the primary action's look, a failure line) becomes one small widget or function each, in `lib/`, so a decision of the look is written once.

**Tech Stack:** Dart workspace (melos), Flutter 3.50.1, `material_ui`, go_router, the `chimera_l10n` catalog (en, pt-BR), Playwright and Safari browser tests, `bifrost_ui` (the unreleased 0.3.0 branch, by commit, until it is tagged).

**Spec:** `docs/superpowers/specs/2026-12-24-bifrost-design.md` in the bifrost repository (`/home/dev/repositories/bifrost`): "Layout", "Components", "Theme switch", "Logo family", "Rollout after the pilot". How an app adopts Bifrost: `docs/adopting.md`, `docs/components.md`, `docs/layout.md` there. The survey this plan argues from: `/home/dev/repositories/.superpowers/pilot/chimera/survey.md` (cited as "survey §n"). The closest worked example is `/home/dev/repositories/fortuna-ui` on `feature/bifrost-redesign` (web and desktop, go_router, screens that own their bar, icon fingerprints, the capture harness); cerberus-ui (same branch name) is the app with no shell.

Work happens in `/home/dev/repositories/chimera` on branch `feature/bifrost-redesign` from `develop` (`fd0476a`). Tasks 0 and 9a happen in `/home/dev/repositories/bifrost`.

## Global Constraints

- **Look only**, with one exception the owner asked of every app (Decision 1): no API, data, route or flow change; no new screen, page, navigation, search or setting. `/` stays the only way to a tool; no page gains a back or home action (survey §4: listed for the owner).
- **Texts:** every string of `packages/chimera_l10n/lib/src/message_catalog.dart` stays byte-identical in both languages. The only additions are `theme.system` (`System` / `Sistema`). No English literal is written in `lib/`.
- **Keys:** every `Key` in `apps/chimera_gui/lib` stays (553 literal, 22 built), on a widget of the same type.
- **Widget types stay** where a test casts or finds by type (survey §6): a page's submit or generate button is an `ElevatedButton`; file, paste, copy and save are `OutlinedButton`s; `FilledButton`, `TextButton`, `DropdownButtonFormField`, `SegmentedButton`, `ChoiceChip`, `SwitchListTile`, `CheckboxListTile`, `SelectableText`, `SelectionArea`, `TextField`, `Image`, `RawImage`, `DataTable` stay what they are. No page gains a `SingleChildScrollView`, a `TextField` or a focusable widget; a page's one `SingleChildScrollView` and the 240 and 320 px result scroll boxes stay.
- **Semantics stay:** every `Semantics` node, its label, role, `liveRegion` and `header` flag as today; nothing is added inside a result region; an icon added for the look is wrapped in `ExcludeSemantics`. The browser tests read accessible names (`tests/web`): a home button's whole accessible text is its label.
- **Focus order stays:** every `FocusTraversalGroup` and its policy as today; the order of focusable widgets in a page and on home is unchanged. The one new focusable is the theme switch's System segment.
- **The one rule** (`docs/adopting.md`): no `Color(0x`, `Colors.`, `styleFrom`, `ButtonStyle(`, `Theme(data:`, `ThemeData(` or `copyWith` of a theme in `apps/chimera_gui/lib`, except in `look.dart` (Task 4), whose exceptions are named and bounded. Colours from `Theme.of(context)` / `BifrostColors.of(context)`; sizes from `BifrostSpace`, `BifrostRadius`, `BifrostSizes`; code and data output in `BifrostTextStyles.mono`. A look problem every app would have is reported for Bifrost, not patched here.
- **Layout:** a page's content starts at the page inset (`context.bifrostPageInset`), under its bar's title, and keeps its present cap (720, or 960, 800, 640, 520 where a page has one), start-aligned (Bifrost ruling R42). The compare pages' two columns from 720 px and the analysis page's from 520 px stay.
- **Both themes and every width:** light and dark; 320 px (the tests' floor), 360, 768 and 1440 px; text at twice its size. No overflow, every action reachable. Every colour pair the app composes is WCAG AA in both themes (a test computes them, Task 4).
- **Not touched:** `apps/chimera_cli`, `packages/chimera_core`, `chimera_platform`, `chimera_utilities`; `yggdrasil.yml`, `ci/`, `.github/`, `deploy/`, `tool/` at the root, `tests/web` (unless a task names the file and the reason); application ids, package and binary names. `tool/check_boundaries.dart` keeps passing unchanged. The root `pubspec.lock` is committed with the new dependency.
- **Tests first**, named Given-When-Then as the repository does. An existing test changes only where this plan changes what it pins (the theme's default, Task 3); each change is listed with its reason, and no assertion is weakened.
- **The loop, from the repository's root unless said:** `dart format --output=none --set-exit-if-changed apps packages test tests tool`; `dart analyze --fatal-infos`; `dart run tool/check_boundaries.dart`; `dart test test`; and in `apps/chimera_gui`, `flutter test test` (the widget suite, which runs on this machine). `dart test` in `packages/chimera_l10n` when the catalog changes. Never two heavy runs at once (6 CPUs, 8 GB for everything). The integration tests (`ci-check native-linux`), the browser tests (`ci-check browser-tests`) and `ci-check accessibility-performance` are run by the controller after Tasks 2, 5 and 10, not by a task.
- **Commits:** lowercase Conventional Commits, subject at most 50 characters, imperative, a body wrapped at 72 that says why, authored and committed as the owner (the rules file gives the identity), no trailer. Never amend, rebase, squash or push.
- No release, no merge: the pull request is the owner's to merge.

## Decisions

1. **The theme follows the system by default, with System, Light and Dark to choose from.** The owner asked it of every app. It replaces "light or dark, default light" (Business Rules line 58, FR-PL-07, the SRD's preference table, the Technology Stack Document, UC-42), which Task 3 rewrites. A stored `light` or `dark` is honoured; nothing stored, or anything else, is System. `theme.description` ("Choose a light or dark appearance…") is not reworded: listed for the owner.
2. **No shell and no grouping.** A rail, a bar or categories would be new navigation and new texts, and a tool list beside a page would put two buttons of one name on screen (41 of the 52 labels are clicked by name in the browser tests). Home stays a list of the same 52 buttons in today's order.
3. **A home button stays an `ElevatedButton`** (the accessible node the browser tests click is unchanged), drawn by Bifrost's theme, as wide as its grid cell, label at the start, a chevron at the end.
4. **A page's submit or generate button reads as the primary action:** it keeps its type and takes Bifrost's filled look through one named function, `primaryActionStyle(context)`. The theme's own `ElevatedButton` is the tonal one, which home's buttons take.
5. **One page frame, one result panel, one failure line**, shared (`tool_page.dart`, `result_panel.dart`, `look.dart`): 52 pages repeat them today, and the look is decided once. They wrap; they do not replace a page's own widgets, Keys or Semantics.
6. **Outputs that are code or data are set in `BifrostTextStyles.mono`**: hashes, checksums, Base64, JWTs, UUIDs, certificates, JSON, YAML, CSV, SQL, XML, escaped text, cron fields, numbers in a base. Prose results (lorem, a person's data, analysis counts) stay in the text face.
7. **Bifrost by commit, from its 0.3.0 branch:** the web tests forbid a font request while a flow runs, and typed emoji must come from Chimera's bundled font. That needs Bifrost's fallback fix (0.3.0) and a way to add the app's own fallback families (Task 0). The pull request is a WIP until 0.3.0 is tagged.
8. **Window titles become `Chimera`** on Linux and Windows, and the Windows version block's `FileDescription` and `ProductName` with them, as Fortuna's did: `chimera_gui` is Flutter's placeholder. `CompanyName`, `InternalName`, the binary and the application id stay.
9. **Packaging stays:** no `.desktop` file or hicolor icons in the `.deb`, no `SetupIconFile` in the Windows installer (`deploy/`): listed for the owner. The Linux window icon is loaded from the bundle, as Fortuna's.
10. **Evidence at 360 × 760, 768 × 1024 and 1440 × 900**, light and dark, English, with home also in Portuguese; a few states at 320 × 568 with text at twice its size.

## Review Focus

1. **Typed emoji and unusual glyphs on the web make no font request** (`tests/web/fonts.spec.mjs`, the network policies). Bifrost's styles must carry Chimera's fallback families unprefixed. Tests in Tasks 0 and 2; the browser run after Task 2.
2. **320 px at twice the text size** on home's grid and on a restyled page of each family: no overflow, every button at least 48 px, the result still scrolls in its box. Tests in Tasks 5 to 8.
3. **Tab order and the walk to the preference panels:** the same order on every page; from home's first button, Language is reached in at most 120 Tabs with the System segment added. Tests in Tasks 3 and 5.
4. **Contrast of what Chimera composes, in dark as well as light:** a failure line, a warning, the compare pages' removed and added spans with their icons, a result panel's edge, a disabled primary action. Test in Task 4; the spans in Task 7.
5. **A preference stored before this change:** `light` and `dark` are honoured; nothing stored, `system` or junk follows the system; a store that fails leaves the system's theme and says "not saved". Test in Task 3.

---

### Task 0 (bifrost): An app's own fallback fonts

**Where:** `/home/dev/repositories/bifrost`, branch `feature/shell-footer` (pull request 8, the unreleased 0.3.0), in a worktree; never the main checkout, never amend or rebase (Orpheus and Alexandria pin its commit `73adad6`).

**Files:**
- Modify: `packages/bifrost_ui/lib/src/theme/type_style.dart`, `bifrost_theme.dart`, the component theme builders that call `bifrostTypeStyle`, `text_styles.dart`, `docs/adopting.md`, `docs/components.md` or `docs/tokens.md` (where fonts are described), `CHANGELOG.md`
- Test: `packages/bifrost_ui/test/theme/` (extend the theme's tests)

**Interfaces:**
- Produces: `BifrostTheme.light({required BifrostAccent accent, bool? touchTargets, List<String> fontFamilyFallback = const []})` and the same on `dark`. Every text style of the returned theme (the text theme, every component theme, the app bar's) resolves its `fontFamilyFallback` to Bifrost's own fallback (JetBrains Mono, with its package prefix) followed by the app's families **exactly as given, with no package prefix**. A documented way to give the same list to a static style an app uses directly (`BifrostTextStyles.mono`), for instance `BifrostTextStyles.withFallback(style, families)` or a style built without `package:`: choose the smallest that works and say why.

- [ ] **Step 1: Failing tests.** `GivenAnAppsFallbackFamilies_WhenTheThemeIsBuilt_ThenEveryTextStyleNamesThemUnprefixedAfterBifrostsOwn` (walk `textTheme`, `primaryTextTheme`, the app bar, buttons, inputs, list tiles, chips, dialogs, tooltips, the data table, navigation: every `TextStyle` the theme holds); `GivenNoFallbackFamilies_WhenTheThemeIsBuilt_ThenItIsTheThemeOfToday` (equal to the present theme: same families, same fallback); `GivenTwoFallbackLists_WhenThemesAreBuilt_ThenTheCacheKeepsThemApart`; the static style's recipe; light and dark.
- [ ] **Step 2: Implement.** `TextStyle` prefixes every fallback with `packages/<package>/` when the style has a `package` (`flutter/lib/src/painting/text_style.dart`), so a style that must name an app's family cannot carry `package:`: name Bifrost's own families by their full `packages/bifrost_ui/…` names instead, and keep what `Theme.of` and `TextStyle.lerp` need (`inherit`, baseline, decoration) as today. The goldens of the package and the gallery must pass unchanged, without regenerating.
- [ ] **Step 3: Docs and changelog.** `docs/adopting.md`: when an app needs it (its own emoji or script font on the web, where a missing glyph is otherwise fetched) and how. `CHANGELOG.md` `[Unreleased]` → Added.
- [ ] **Step 4:** `FLUTTER_SDK_DIR=~/sdk/flutter bash ci/analyze-and-test.sh` and `bash ci/tools.sh`: both exit 0.
- [ ] **Step 5: Commit** (`feat: let an app add fallback fonts`, docs in their own commit).

### Task 1: Screenshot harness and the "before" set

**Files:**
- Create: `apps/chimera_gui/tool/screenshots/capture_test.dart`, `screenshot_support.dart`, `screens.dart`

**Interfaces:**
- Produces: in `apps/chimera_gui`, `flutter test tool/screenshots/capture_test.dart --dart-define=SHOTS=<set>` writes `build/screenshots/<set>/<state>_<light|dark>_<360|768|1440>.png`, `build/screenshots/<set>/small/<state>_<light|dark>_320x2.png` for the states marked small, and `overflows.txt` / `exceptions.txt` beside them when a capture overflowed or threw (the run does not fail on an overflow: the old app may have some; it lists them).

- [ ] **Step 1:** Build the harness after `/home/dev/repositories/fortuna-ui/tool/screenshots/` (same naming, real fonts loaded, exceptions and overflows recorded, a brightness guard that reads the theme under the app). It pumps the real `ChimeraApp` with fakes, as `apps/chimera_gui/test/widgets/app_test.dart` does, at an `initialLocation`. The theme is set **both** ways so one harness serves before and after: a fake `PreferenceGateway` that answers `dark` or `light`, and `platformBrightnessTestValue`. Fonts: Roboto from the SDK's cache for "before"; the emoji font is not loaded (say so in the header). No network, no native process, a fixed `currentTime`.
- [ ] **Step 2: States** (survey §10's table, about 58): home in English and in Portuguese, home scrolled to the preference panels, the theme panel saved and not saved, home with the update button; for each page family the empty form, a result, a long result in its scroll box, a failure; the compare pages with differences; the generators; the native forms supported, running and refused on the web; the two confirmation dialogs; the base64 image preview; the QR preview; the JSON table wider than the window. Mark eight of them small (home, a family A page with a result and with a failure, a generator, text compare, a native form, a dialog, the QR preview).
- [ ] **Step 3:** Run with `SHOTS=before`; open six images (one per width and theme) and two small ones; copy the set to `/home/dev/repositories/.superpowers/pilot/chimera/before/`. Format and analyze clean (CI formats `apps`). Confirm no check picks the harness up (`ci/accessibility-performance.sh` names `test/…` paths) and that `test/foundation/workspace_layout_test.dart` passes with the new folder.
- [ ] **Step 4: Commit** (`test: add a screenshot harness`).

### Task 2: Depend on Bifrost and take its theme

**Files:**
- Modify: `apps/chimera_gui/pubspec.yaml`, the root `pubspec.lock`, `apps/chimera_gui/lib/app.dart` (the two `ThemeData`), `apps/chimera_gui/fonts/README.md`, `apps/chimera_gui/web/font-fallback/README.txt`, the harness (Bifrost's fonts for "after")
- Create: `apps/chimera_gui/lib/chimera_theme.dart`, `apps/chimera_gui/test/chimera_theme_test.dart`, `apps/chimera_gui/test/look_guard_test.dart`

**Interfaces:**
- Consumes: Task 0's `fontFamilyFallback`.
- Produces: `ChimeraTheme.light()` / `ChimeraTheme.dark()` = `BifrostTheme.light(accent: BifrostAccents.chimera, fontFamilyFallback: chimeraFontFallback)` / `.dark(…)`; `chimeraFontFallback` = today's list (`['Roboto', 'Noto Color Emoji']` on the web, empty elsewhere), in one place. The dependency: `bifrost_ui: git: {url: https://github.com/artur-rios/bifrost.git, path: packages/bifrost_ui, ref: <Task 0's head commit> # 0.3.0 once it is tagged}`.

- [ ] **Step 1: Failing tests.** `GivenTheWeb_WhenTheThemeIsBuilt_ThenBodyTextFallsBackToRobotoThenTheBundledEmoji` (unprefixed, after Bifrost's own; use `debugDefaultTargetPlatformOverride`/a parameter rather than `kIsWeb` if the list must be testable off the web); `GivenEitherTheme_WhenBuilt_ThenTheAccentIsChimeras`; `GivenLib_WhenScanned_ThenNoColourLiteralOrThemeOverrideIsOutsideTheNamedFiles` (the one rule's patterns over `lib/`, paths normalised for Windows, with a complement test that each named exception still exists; at this task the allow-list is `chimera_theme.dart` and the files Tasks 4 to 8 will clear, each named with its task, so the list shrinks to `look.dart` by Task 8).
- [ ] **Step 2: Implement** the dependency and the theme; `flutter pub get` at the root; remove the two seeded `ThemeData`. Keep `themeMode:` and everything else of `MaterialApp.router`.
- [ ] **Step 3: The whole widget suite** (`flutter test test` in `apps/chimera_gui`). Fix what the theme alone breaks **without touching a test's assertion**: a 48 px target, a contrast guideline, an overflow at 320 px. If a test can only pass by changing what it pins, stop and report it with the measure.
- [ ] **Step 4:** Rewrite the two font READMEs' sentences that the change makes false (Latin text is Geist now; Roboto and the emoji font are fallbacks). `SHOTS=after` runs; open home and one page in both themes.
- [ ] **Step 5: Commit** (`build: depend on bifrost`, `feat: take bifrost's theme`, `test: guard the one rule`, `docs: …`).

After this task the controller runs `ci-check analyze-and-test` (does the image fetch a git dependency?), `ci-check browser-tests` (fonts and the no-request policy) and `ci-check native-linux`.

### Task 3: The theme switch gains System

**Files:**
- Modify: `apps/chimera_gui/lib/theme_preferences.dart`, `apps/chimera_gui/lib/router.dart` (`_ThemePreferencePanel` only), `packages/chimera_l10n/lib/src/message_catalog.dart` (two new entries) and its tests, `docs/initial/Business Rules.md`, the SRD (FR-PL-07 and the preference table), the Technology Stack Document, the use cases (UC-42)
- Test: `apps/chimera_gui/test/theme_preferences_test.dart`, `apps/chimera_gui/integration_test/theme_preferences_test.dart`, `packages/chimera_l10n/test/`

**Interfaces:**
- Produces: `ThemePreferenceController.mode` starts as `ThemeMode.system`; `restore` maps `dark` → dark, `light` → light, anything else → system; `select` accepts the three and stores `system`, `light` or `dark`; a failed read leaves system and `notSaved`. The panel's `SegmentedButton<ThemeMode>(key: Key('theme-selector'))` has three segments in the order System, Light, Dark, still vertical, each at least 48 px; `theme-status` announces as today, with the new name.

- [ ] **Step 1: Tests first**, changing the four that pin "default light" and saying so in the report: nothing stored → system; `system` → system; junk → system; `light`, `dark` honoured; selecting System stores `system` and announces "System theme applied and saved." / the Portuguese form the template gives; the three segments' sizes and labels; with the platform dark and nothing stored the app is dark, and Light overrides it. The catalog's completeness tests gain `theme.system`.
- [ ] **Step 2: Implement.** No other string changes; `theme.description` stays.
- [ ] **Step 3: The Tab walk.** A test that from home's first button the language selector is focused within 120 Tabs (the browser test's budget), and that the theme panel's order is System, Light, Dark.
- [ ] **Step 4: Requirements.** Rewrite only the sentences that said light or dark, default light; UC-42 gains the System choice in its main flow. Read `tests/web/smoke.spec.mjs` and `tests/web/safari_smoke.dart`'s theme and language flows against the new panel and say, in the report, why each still passes (they click `Dark`, expect `dark` stored and `aria-current`); change neither file.
- [ ] **Step 5: Commit** (`feat: follow the system's theme by default`, docs in their own commit).

### Task 4: The shared look: page frame, result panel, primary action, failure line

**Files:**
- Create: `apps/chimera_gui/lib/tool_page.dart`, `result_panel.dart`, `look.dart`, and their tests under `apps/chimera_gui/test/widgets/`; `apps/chimera_gui/test/contrast_test.dart`
- Modify: two pages as the proof, `url_encode_page.dart` (family A) and `uuid_page.dart` (family B)

**Interfaces:**
- Produces:
  - `ToolPage({required String title, required Widget child, double maxWidth = 720, List<Widget>? actions, Widget? leading})`: the page's `Scaffold` with `appBar: bifrostPageBar(context, AppBar(title: Text(title), leading: leading, actions: actions))`, a `SafeArea`, the page's one `SingleChildScrollView` padded by the page inset at the sides and `BifrostSpace` above and below, and the child capped at `maxWidth`, start-aligned. It adds no focusable, no `Semantics`, no second scroll view. `child` is the page's own `FocusTraversalGroup`/`Column`, untouched.
  - `ResultPanel({required Widget child, double? maxHeight})`: the bordered surface of a result (Bifrost's container colour, hairline and radius), which today's 29 `Container(decoration: BoxDecoration(border…))` become; with `maxHeight` it constrains, it does not scroll (the page's own scroll box stays inside it).
  - `look.dart`: `primaryActionStyle(BuildContext)` (Decision 4: Bifrost's filled look for an `ElevatedButton`, enabled, disabled, hovered, focused; read from the theme, no colour argument); `FailureLine({required Widget child})` and `WarningLine({required Widget child})`: an error or warning glyph, excluded from semantics, beside the page's own `Text`/`Semantics` child, whose words take the error or the text colour from the theme; `monoOf(BuildContext)` (`BifrostTextStyles.mono` in the ambient colour, with Chimera's fallback).

- [ ] **Step 1: Tests first.** The frame: one scroll view, the bar is an `AppBar` whose title is found by `find.descendant(of: find.byType(AppBar), …)`, content starts at the page inset at 360, 768 and 1440 and is capped; nothing overflows at 320 px with text at twice its size; no focusable added. The panel: its edge and surface are the theme's in both themes. The primary action: an `ElevatedButton` with the style is at least 48 px high, its label on its fill is AA enabled, and it is told from a disabled one. The failure line: its `Semantics` tree equals the child's alone (compare `SemanticsNode` data with and without the line). `contrast_test.dart`: every pair these compose (failure words on the page and on a result panel, warning glyph, panel edge at 3:1, primary label on fill), light and dark.
- [ ] **Step 2: Implement**, then move `url_encode_page.dart` and `uuid_page.dart` onto them: the frame, the panels, the submit or generate button's style, the failure and notice lines, the explicit `OutlineInputBorder()`s removed so the theme's input draws, the `SizedBox` gaps on `BifrostSpace`, the result in `monoOf` where Decision 6 says. Their existing tests pass unedited, the integration test's Tab order for url-encode included (read `integration_test/app_test.dart:100-116`).
- [ ] **Step 3:** `SHOTS=after`; open both pages at three widths in both themes and at 320 × 2; report what reads wrong.
- [ ] **Step 4: Commit** (`feat: add the tool page's frame and panel`, `feat: draw two pages from bifrost`).

### Task 5: Home

**Files:**
- Modify: `apps/chimera_gui/lib/router.dart` (the home page and the two preference panels)
- Test: `apps/chimera_gui/test/widgets/home_test.dart` (create), the existing home tests unedited

- [ ] **Step 1: Tests first.** The 52 `open-*` keys are `ElevatedButton`s in today's order (compare the order with `git show develop:apps/chimera_gui/lib/router.dart`), each one's accessible name exactly its label; columns: one below 600 px, two from 600, three from 1024, four from 1440, every button as wide as its cell and at least 48 px high, gaps equal; the grid is capped at `BifrostSizes.listMax` and starts at the page inset; Tab visits the buttons in today's order at every width; nothing overflows at 320 px with text at twice its size in English or Portuguese; the heading is still the `app-title-heading` header; the panels follow the grid.
- [ ] **Step 2: Implement.** The heading: Chimera's name in the display style, the description under it in the muted colour (the mark joins it in Task 9b). The buttons in a grid (a `LayoutBuilder` and rows, or a `Wrap` with computed widths: no scroll view of its own, no lazy list: every button stays built, as tests find them off screen); label at the start, a chevron at the end, excluded from semantics. The two preference panels as Bifrost's cards, side by side from 768 px, stacked below, each capped as today. `SafeArea` and the page inset added around the whole (today the page has neither).
- [ ] **Step 3:** `flutter test test`; `SHOTS=after`; open home in both languages, both themes, three widths and 320 × 2.
- [ ] **Step 4: Commit** (`feat: draw home as a grid of tools`).

After this task the controller runs `ci-check browser-tests` and `ci-check native-linux` again.

### Task 6: Page pass, the encoders and decoders

**Files:** `alphabet_{encode,decode}_page.dart`, `base64_{encode,decode}_page.dart`, `cipher_{encode,decode}_page.dart`, `url_decode_page.dart`, `html_{encode,decode}_page.dart`, `gzip_{compress,decompress}_page.dart`, `qr_{encode,decode}_page.dart`, `jwt_{create,inspect}_page.dart`, `certificate_{inspect,convert}_page.dart`, `checksum_generate_page.dart`, `hash_generate_page.dart` (19 files), and their tests (additions only)

- [ ] **Step 1: Tests first**, per page where none pins it yet: nothing overflows at 320 px with text at twice its size with a result shown; the result's text is mono where Decision 6 says; the submit button has the primary look.
- [ ] **Step 2: Each page onto Task 4's pieces**, exactly as the two proof pages: frame, panels, primary action, failure and warning lines (the hash page's warning, the JWT page's untrusted notice: its one `FontWeight` goes), inputs from the theme, gaps on `BifrostSpace`, the 18 `styleFrom(minimumSize: Size(48, 48))` removed where the theme already gives 48 px (prove it with the existing size tests; where it does not, stop and report). The QR preview fits a 320 px window (it is a fixed 320 px box today: constrain it to the width available, same pixels when there is room). Chips, dropdowns and segmented buttons from the theme.
- [ ] **Step 3:** The widget suite; the guard's allow-list loses these files; `SHOTS=after`, six pages opened.
- [ ] **Step 4: Commit**, one commit per pair of pages or per small group, each green.

### Task 7: Page pass, data, text and the compare pages

**Files:** `cron_page.dart`, `date_page.dart`, `number_base_page.dart`, `json_{table,csv,yaml,format}_page.dart`, `sql_format_page.dart`, `xml_format_page.dart`, `text_{escape,unescape,transform,analyze,compare}_page.dart`, `list_compare_page.dart` (15 files), and their tests (additions only)

- [ ] **Step 1: Tests first:** as Task 6; the JSON table scrolls sideways inside its panel and the page does not; the compare pages keep two columns from 720 px and one below; a removed and an added span are told apart by their icon and words as today, and each span's text on its fill is AA in both themes (extend `contrast_test.dart`).
- [ ] **Step 2: Each page onto Task 4's pieces.** The spans keep their container colours from the scheme (`errorContainer`, `primaryContainer`), their icons and their order.
- [ ] **Step 3:** as Task 6.
- [ ] **Step 4: Commit**, in small groups.

### Task 8: Page pass, the generators, the native forms and the dialogs

**Files:** `card_page.dart`, `identity_document_page.dart`, `lorem_page.dart`, `password_page.dart`, `person_page.dart` (generators); `dotnet_{build,test,clean,bump,library,project,tag}_page.dart`, `minimal_library_page.dart`, `project_template_page.dart`, `type_periodic_page.dart`, `update_page.dart` (native forms), and their tests (additions only)

- [ ] **Step 1: Tests first:** as Task 6; a native form refused on the web shows its explanation in the muted colour with no action or a disabled one, as today; the two confirmations (`dotnet-clean-*`, `update-apply-*`) open through `showBifrostDialog` with the same Keys, button types and texts, the confirming button last, and leaving by the barrier or Escape still means cancel (pin what happens today first, then keep it).
- [ ] **Step 2: Implement.** Progress indicators from the theme; a run's output in `monoOf` inside a `ResultPanel`, its `SelectionArea` kept; the type-periodic page keeps its home button as the bar's `leading`.
- [ ] **Step 3:** The widget suite; the guard's allow-list is now `look.dart` and `chimera_theme.dart` only, and its complement test names every exception; `SHOTS=after`, all states opened once at one width per theme, the list of what reads wrong in the report.
- [ ] **Step 4: Commit**, in small groups.

### Task 9a (bifrost): Chimera's icon set

**Where:** `/home/dev/repositories/bifrost`, a new branch `feature/chimera` cut from `origin/feature/alexandria` (the icon branches stack: fortuna, cerberus, orpheus, alexandria), in a worktree.

**Files:** `logos/logos.json` (`"render": true` for chimera), `logos/chimera/dist/` (generated), `logos/chimera/symbol-small.svg` only if needed, `docs/logos.md`, `CHANGELOG.md`, `tools/test/` (the tests that list rendered apps)

- [ ] **Step 1:** Turn the render on, run the generator (`npm run generate --prefix tools`, Node at `~/sdk/node/bin`), look at the contact sheet and at `favicon-16.png` and the 16 px `.ico` frame enlarged. If the two chevrons and the curve close up at 16 and 24 px, add a `symbol-small.svg` in the family's manner (the other apps' small symbols are the model: fewer, heavier strokes, same accent, same tile) and render again. Say in the report what was judged and show the pixels' measure (stroke width in device pixels).
- [ ] **Step 2:** `bash ci/tools.sh` exit 0 (the generated files up to date, the tool tests updated for one more rendered app). Only `logos/logos.json`, `logos/chimera/`, `logos/family.png` if it is regenerated, the docs and tests change.
- [ ] **Step 3: Commit** (`feat: render chimera's icon set`).

### Task 9b: Icons, the brand, titles and the platform shells

**Files:**
- Modify: `apps/chimera_gui/web/index.html`, `web/manifest.json`, `web/favicon.png`, `web/icons/*`, `windows/runner/resources/app_icon.ico`, `windows/runner/main.cpp`, `windows/runner/Runner.rc`, `linux/runner/my_application.cc`, `linux/CMakeLists.txt`, `apps/chimera_gui/pubspec.yaml` (the brand asset), `apps/chimera_gui/lib/router.dart` (the mark beside home's heading)
- Create: `web/favicon.svg`, `web/favicon-16.png`, `web/favicon-48.png`, `web/apple-touch-icon.png`, `linux/runner/resources/app_icon.png`, `assets/brand/mark.png` (+ `2.0x`, `3.0x`), `apps/chimera_gui/test/platform_shells_test.dart`, `apps/chimera_gui/test/support/icon_fingerprints.dart`

- [ ] **Step 1: Tests first**, after Fortuna's `test/platform/shells_test.dart` and `test/support/icon_fingerprints.dart`: every copied file equals Bifrost's by length and a fingerprint that needs no new package (as cerberus-ui's does; `crypto` is not a dependency of the GUI), and byte for byte when a Bifrost checkout is beside the repository; no file is Flutter's placeholder (their fingerprints are listed as forbidden); `index.html` links the SVG and PNG favicons and the touch icon and has the two `theme-color` metas for light and dark; the manifest's colours are Bifrost's tile colour and its icons exist; the window titles are `Chimera`; the tests the browser suite makes of `index.html` and the manifest (title, description, names) still hold: read `tests/web` for them.
- [ ] **Step 2: Copy** from Task 9a's `logos/chimera/dist/` by Fortuna's map; the Linux icon installed beside the bundle's data and loaded by the runner as Fortuna's `my_application.cc` does, the Wayland workaround in Chimera's runner left as it is; titles per Decision 8. The mark (32 px, excluded from semantics) beside home's heading.
- [ ] **Step 3:** The widget suite; `flutter build linux` is not available here: say so; the controller runs `ci-check native-linux`.
- [ ] **Step 4: Commit** (`feat: take bifrost's icons`, `feat: name the windows chimera`).

### Task 10: Documents, changelog and the final capture

**Files:** `CHANGELOG.md`, `CONTRIBUTING.md` (a short "The look" section: the one rule, the shared pieces, the guard, the harness, how icons are refreshed), `docs/operations/accessibility-review.md` (the entry its own rule asks for when the shell changes), `README.md` only if a sentence became false

- [ ] **Step 1:** Write them. The changelog under `[Unreleased]`, in the file's voice: Changed (the look, home's grid, the theme's System choice and new default, monospace outputs, the icons and window titles) and Fixed only for what was a fault of the old app that a test now pins.
- [ ] **Step 2: Final capture.** `SHOTS=after`; copy to `/home/dev/repositories/.superpowers/pilot/chimera/after/`; compare the lists of overflows before and after.
- [ ] **Step 3: The report for the pull request:** existing tests changed and why; the states with no "before"; the owner's list (no way back on desktop; the description that still says light or dark; grouping and search on home; the empty half of a wide window; packaging icons; the Windows version block; anything a task listed); Bifrost's backlog; what was not run.
- [ ] **Step 4: Commit** (`docs: record the redesign`).
