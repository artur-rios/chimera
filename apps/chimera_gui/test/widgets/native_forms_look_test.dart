import 'dart:async';

import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/dotnet_bump_page.dart';
import 'package:chimera_gui/dotnet_clean_page.dart';
import 'package:chimera_gui/dotnet_library_page.dart';
import 'package:chimera_gui/dotnet_project_page.dart';
import 'package:chimera_gui/dotnet_tag_page.dart';
import 'package:chimera_gui/look.dart';
import 'package:chimera_gui/minimal_library_page.dart';
import 'package:chimera_gui/project_template_page.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:chimera_gui/tool_page.dart';
import 'package:chimera_gui/type_periodic_page.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

const _catalog = MessageCatalog();

/// A long refusal from a service, so that a narrow window wraps it.
const _refusal = 'dotnetClean.invalidRoot';

/// One native form, as its look test needs it.
final class _Form {
  const _Form({
    required this.page,
    required this.action,
    required this.first,
    required this.inputs,
    required this.showResult,
    required this.result,
    this.controls = const {},
    this.maxWidth = 720,
    this.unsupported,
    this.refusedAction = _Refused.disabled,
    this.leading = false,
  });

  /// The page, [supported] or refused as on the web (where the page can be).
  final Widget Function({required bool supported}) page;

  /// The page's primary action.
  final Finder action;

  /// The form's first control.
  final Finder first;

  /// The page's own inputs, by name.
  final Map<String, Finder> inputs;

  /// Brings the page to show its result.
  final Future<void> Function(WidgetTester tester) showResult;

  /// The result's words.
  final Finder result;

  /// The page's other controls, by name: its switches, its mode selector,
  /// the action that follows the result.
  final Map<String, Finder> controls;

  /// The page's width cap.
  final double maxWidth;

  /// The catalog key of the explanation the page shows on the web, when it
  /// shows one before any action.
  final String? unsupported;

  /// What the page does with its action on the web.
  final _Refused refusedAction;

  /// Whether the page's bar has a button before its title: the content
  /// then starts under that button's glyph, the bar's first item, and not
  /// under the title.
  final bool leading;
}

enum _Refused { disabled, absent }

final class _CleanGateway implements DotnetCleanGateway {
  _CleanGateway({
    this.paths = const ['Chimera.Sample/bin', 'Chimera.Sample/obj'],
  });

  /// The directories the scan finds, under the root.
  final List<String> paths;
  @override
  Future<String> resolveRoot(String? root) async => '/work/src';
  @override
  Future<List<String>> discover(String root) async => [
    for (final path in paths) '$root/$path',
  ];
  @override
  Future<void> validateRoot(String root) async {}
  @override
  Future<void> deleteArtifact(String root, String path) async {}
}

Finder _key(String key) => find.byKey(Key(key));

/// A service that refuses with [_refusal].
final class _Refuses<Q, R> implements OperationService<Q, R> {
  const _Refuses();

  @override
  Future<ChimeraResult<R>> execute(Q request) async => ChimeraFailure<R>(
    kind: FailureKind.validation,
    code: 'refused',
    messageKey: _refusal,
  );
}

/// The tag service: refuses with [_refusal], or never answers when
/// [pending].
final class _TagService implements DotnetTagOperationService {
  const _TagService({this.pending = false});

  final bool pending;

  @override
  Future<ChimeraResult<DotnetTagOutput>> execute(
    DotnetTagRequest request, {
    OperationCancellation? cancellation,
  }) async {
    if (pending) return Completer<ChimeraResult<DotnetTagOutput>>().future;
    return const ChimeraFailure<DotnetTagOutput>(
      kind: FailureKind.validation,
      code: 'refused',
      messageKey: _refusal,
    );
  }
}

/// The refusal's words, as a page shows them.
Finder _refused() => find.textContaining(_catalog.lookup('en', _refusal));

/// The native forms drawn from the shared pieces (plan Task 8): what their
/// behaviour tests do not pin.
void main() {
  final forms = <String, _Form>{
    'dotnet clean': _Form(
      page: ({required supported}) => DotnetCleanPage(
        catalog: _catalog,
        localeTag: 'en',
        supported: supported,
        service: DotnetCleanService(_CleanGateway()),
      ),
      action: _key('dotnet-clean-preview'),
      first: _key('dotnet-clean-root'),
      inputs: {'root': _key('dotnet-clean-root')},
      showResult: (tester) => tapInView(tester, _key('dotnet-clean-preview')),
      result: find.byType(SelectableText),
      controls: {'delete': _key('dotnet-clean-delete')},
      maxWidth: 800,
      unsupported: 'dotnetClean.unsupported',
      refusedAction: _Refused.absent,
    ),
    'dotnet bump': _Form(
      page: ({required supported}) => DotnetBumpPage(
        catalog: _catalog,
        localeTag: 'en',
        supported: supported,
        service: const _Refuses<DotnetBumpRequest, DotnetBumpOutput>(),
      ),
      action: _key('dotnet-bump-apply'),
      first: _key('dotnet-bump-project'),
      inputs: {
        'project': _key('dotnet-bump-project'),
        'mode': _key('dotnet-bump-mode'),
        'version': _key('dotnet-bump-version'),
      },
      showResult: (tester) async {
        await tester.enterText(_key('dotnet-bump-version'), '2.0.0');
        await tapInView(tester, _key('dotnet-bump-apply'));
      },
      result: _refused(),
      maxWidth: 800,
      unsupported: 'dotnetBump.unsupported',
      refusedAction: _Refused.absent,
    ),
    'dotnet tag': _Form(
      page: ({required supported}) =>
          const DotnetTagPage(service: _TagService()),
      action: _key('dotnet-tag-create'),
      first: _key('dotnet-tag-project'),
      inputs: {
        'project': _key('dotnet-tag-project'),
        'remote': _key('dotnet-tag-remote'),
      },
      showResult: (tester) => tapInView(tester, _key('dotnet-tag-create')),
      result: _refused(),
      controls: {'push': _key('dotnet-tag-push')},
    ),
    'dotnet library': _Form(
      page: ({required supported}) => const DotnetLibraryPage(
        service: _Refuses<DotnetScaffoldRequest, ScaffoldOutput>(),
      ),
      action: _key('dotnet-library-create'),
      first: find.byType(SegmentedButton<bool>),
      inputs: {
        for (final field in [
          'RootFolder',
          'SolutionName',
          'ProjectName',
          'Author',
          'Company',
          'Description',
          'Version',
          'PackageId',
          'RepositoryUrl',
        ])
          field: _key('dotnet-library-$field'),
      },
      showResult: (tester) => tapInView(tester, _key('dotnet-library-create')),
      result: _refused(),
      controls: {'mode': find.byType(SegmentedButton<bool>)},
    ),
    'dotnet minimal library': _Form(
      page: ({required supported}) => MinimalLibraryPage(
        supported: supported,
        service: const _Refuses<DotnetScaffoldRequest, ScaffoldOutput>(),
      ),
      action: _key('dotnet-minimal-create'),
      first: _key('dotnet-minimal-json-mode'),
      inputs: {
        for (final field in [
          'RootFolder',
          'SolutionName',
          'ProjectName',
          'Author',
          'Description',
        ])
          field: _key('dotnet-minimal-$field'),
      },
      showResult: (tester) => tapInView(tester, _key('dotnet-minimal-create')),
      result: _refused(),
      controls: {'json mode': _key('dotnet-minimal-json-mode')},
      unsupported: 'dotnetMinimal.unsupported',
    ),
    'dotnet project': _Form(
      page: ({required supported}) => const DotnetProjectPage(
        service: _Refuses<DotnetProjectRequest, DotnetProjectOutput>(),
      ),
      action: _key('dotnet-project-create'),
      first: _key('dotnet-project-name'),
      inputs: {
        'name': _key('dotnet-project-name'),
        'parent': _key('dotnet-project-parent'),
      },
      showResult: (tester) async {
        await tester.enterText(_key('dotnet-project-name'), 'Example');
        await tapInView(tester, _key('dotnet-project-create'));
      },
      result: _refused(),
      controls: {'nuget': _key('dotnet-project-nuget')},
    ),
    'project template': _Form(
      page: ({required supported}) => const ProjectTemplatePage(
        service: _Refuses<ScaffoldRequest, ScaffoldOutput>(),
      ),
      action: _key('scaffold-create'),
      first: _key('scaffold-destination'),
      inputs: {'destination': _key('scaffold-destination')},
      showResult: (tester) => tapInView(tester, _key('scaffold-create')),
      result: _refused(),
    ),
    'type periodic': _Form(
      // Off Windows the service refuses to start, with its explanation.
      page: ({required supported}) => const TypePeriodicPage(
        catalog: _catalog,
        localeTag: 'en',
        serviceFactory: TypePeriodicService.new,
      ),
      action: _key('type-periodic-start'),
      first: find.byType(TextField),
      inputs: {'interval': find.byType(TextField)},
      showResult: (tester) => tapInView(tester, _key('type-periodic-start')),
      result: find.textContaining('Linux and web'),
      controls: {'stop': _key('type-periodic-stop')},
      maxWidth: 640,
      leading: true,
    ),
  };

  for (final MapEntry(key: name, value: form) in forms.entries) {
    Future<void> pumpPage(
      WidgetTester tester, {
      bool supported = true,
      Size size = const Size(768, 1024),
      double textScale = 1,
      Brightness brightness = Brightness.light,
    }) => pumpLook(
      tester,
      MaterialApp(
        theme: ChimeraTheme.light(),
        darkTheme: ChimeraTheme.dark(),
        home: form.page(supported: supported),
      ),
      size: size,
      textScale: textScale,
      brightness: brightness,
    );

    group(name, () {
      for (final brightness in Brightness.values) {
        testWidgets(
          'Given${brightness.name}Theme_WhenThePageIsOpen_ThenItIsAToolPageWhoseActionIsThePrimaryOne',
          (tester) async {
            await pumpPage(tester, brightness: brightness);

            if (form.leading) {
              // The glyph, which its button's touch target surrounds.
              final leading = find.descendant(
                of: find.byType(AppBar),
                matching: find.byType(Icon),
              );
              expect(find.byType(ToolPage), findsOneWidget);
              expect(find.byType(SingleChildScrollView), findsOneWidget);
              expect(
                tester
                    .widget<Material>(
                      find
                          .descendant(
                            of: form.action,
                            matching: find.byType(Material),
                          )
                          .first,
                    )
                    .color,
                Theme.of(tester.element(form.action)).colorScheme.primary,
              );
              expect(
                tester.getTopLeft(form.first).dx,
                tester.getTopLeft(leading).dx,
                reason: 'the content starts under the bar\'s first glyph',
              );
            } else {
              expectToolPage(tester, submit: form.action, first: form.first);
            }
          },
        );
      }

      testWidgets('GivenTheInputs_WhenDrawn_ThenTheThemeDrawsTheirOutline', (
        tester,
      ) async {
        await pumpPage(tester);

        expectThemeBorders(tester, form.inputs);
      });

      testWidgets(
        'GivenAWideWindow_WhenAResultIsShown_ThenTheContentKeepsThePagesCap',
        (tester) async {
          await pumpPage(tester, size: const Size(1440, 900));
          await form.showResult(tester);

          expect(tester.getSize(form.action).width, form.maxWidth);
        },
      );

      testWidgets(
        'GivenNarrowLargeText_WhenAResultIsShown_ThenNothingOverflowsAndItIsReachable',
        (tester) async {
          await pumpPage(tester, size: const Size(320, 568), textScale: 2);
          expect(tester.takeException(), isNull);
          await form.showResult(tester);

          await expectReachable(tester, form.result);
          await expectReachable(tester, form.action);
        },
      );

      testWidgets(
        'GivenATallWindow_WhenAResultIsShown_ThenEveryControlIsWholeAndTheTapTargetGuidelinesPass',
        (tester) async {
          final handle = tester.ensureSemantics();
          try {
            await pumpPage(tester, size: const Size(800, 1200));
            await form.showResult(tester);

            expectWholeInView(tester, {
              ...form.inputs,
              ...form.controls,
              'action': form.action,
              'result': form.result,
            });
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
          } finally {
            handle.dispose();
          }
        },
      );

      if (form.unsupported case final unsupported?) {
        testWidgets(
          'GivenTheWeb_WhenThePageIsOpen_ThenItsExplanationIsMutedAndItsActionIs${form.refusedAction.name}',
          (tester) async {
            await pumpPage(tester, supported: false);
            final explanation = find.text(_catalog.lookup('en', unsupported));
            final drawn = tester
                .widget<RichText>(
                  find.descendant(
                    of: explanation,
                    matching: find.byType(RichText),
                  ),
                )
                .text
                .style!
                .color;

            expect(
              find.ancestor(of: explanation, matching: find.byType(MutedLine)),
              findsOneWidget,
            );
            expect(drawn, BifrostColors.of(tester.element(explanation)).muted);
            switch (form.refusedAction) {
              case _Refused.absent:
                expect(form.action, findsNothing);
              case _Refused.disabled:
                expect(
                  tester.widget<ButtonStyleButton>(form.action).onPressed,
                  isNull,
                );
            }
          },
        );

        testWidgets(
          'GivenNarrowLargeText_WhenRefusedOnTheWeb_ThenNothingOverflows',
          (tester) async {
            await pumpPage(
              tester,
              supported: false,
              size: const Size(320, 568),
              textScale: 2,
            );

            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  }

  group('dotnet clean', () {
    Color? fill(WidgetTester tester, String key) => tester
        .widget<Material>(
          find.descendant(of: _key(key), matching: find.byType(Material)).first,
        )
        .color;

    // Ruling C35, one primary per view: preview is the primary until the
    // delete button (the primary) is shown under it, then it steps back to
    // the theme's tonal ElevatedButton; a preview with nothing to delete
    // leaves it the primary.
    for (final brightness in Brightness.values) {
      testWidgets(
        'Given${brightness.name}Theme_WhenAPreviewShowsTheDeleteButton_ThenDeleteIsThePrimaryAndPreviewTheTonalOne',
        (tester) async {
          await pumpLook(
            tester,
            MaterialApp(
              theme: ChimeraTheme.light(),
              darkTheme: ChimeraTheme.dark(),
              home: forms['dotnet clean']!.page(supported: true),
            ),
            brightness: brightness,
          );
          final theme = Theme.of(tester.element(_key('dotnet-clean-preview')));
          expect(
            fill(tester, 'dotnet-clean-preview'),
            theme.colorScheme.primary,
            reason: 'alone, preview is the primary',
          );

          await tapInView(tester, _key('dotnet-clean-preview'));

          expect(
            fill(tester, 'dotnet-clean-delete'),
            theme.colorScheme.primary,
          );
          expect(
            fill(tester, 'dotnet-clean-preview'),
            theme.elevatedButtonTheme.style!.backgroundColor!.resolve({}),
            reason: "the theme's own ElevatedButton, Bifrost's tonal one",
          );
          expect(
            fill(tester, 'dotnet-clean-preview'),
            isNot(theme.colorScheme.primary),
          );
        },
      );
    }

    testWidgets(
      'GivenAPreviewWithNothingToDelete_WhenShown_ThenPreviewStaysThePrimary',
      (tester) async {
        await pumpLook(
          tester,
          MaterialApp(
            theme: ChimeraTheme.light(),
            home: DotnetCleanPage(
              catalog: _catalog,
              localeTag: 'en',
              service: DotnetCleanService(_CleanGateway(paths: const [])),
            ),
          ),
        );
        final theme = Theme.of(tester.element(_key('dotnet-clean-preview')));
        await tapInView(tester, _key('dotnet-clean-preview'));

        expect(_key('dotnet-clean-delete'), findsNothing);
        expect(fill(tester, 'dotnet-clean-preview'), theme.colorScheme.primary);
      },
    );

    testWidgets(
      'GivenAPreview_WhenShown_ThenItsPathsAreMonoInAResultPanelAboveTheDeleteButton',
      (tester) async {
        await pumpLook(
          tester,
          MaterialApp(
            theme: ChimeraTheme.light(),
            home: forms['dotnet clean']!.page(supported: true),
          ),
        );
        await tapInView(tester, _key('dotnet-clean-preview'));
        final preview = find.byType(SelectableText);
        final panel = find.ancestor(
          of: preview,
          matching: find.byType(ResultPanel),
        );

        expect(panel, findsOneWidget);
        expectMono(tester, preview);
        expect(
          tester.getTopLeft(_key('dotnet-clean-delete')).dy -
              tester.getBottomLeft(panel).dy,
          BifrostSpace.s8,
        );
      },
    );
  });

  group('dotnet tag', () {
    testWidgets(
      'GivenATagBeingCreated_WhenItsCancelIsShown_ThenItStandsApartUnderTheCreateButton',
      (tester) async {
        await pumpLook(
          tester,
          MaterialApp(
            theme: ChimeraTheme.light(),
            home: const DotnetTagPage(service: _TagService(pending: true)),
          ),
        );
        await tester.tap(_key('dotnet-tag-create'));
        await tester.pump();

        expect(
          tester.getTopLeft(_key('dotnet-tag-cancel')).dy -
              tester.getBottomLeft(_key('dotnet-tag-create')).dy,
          BifrostSpace.s8,
        );
      },
    );
  });

  group('type periodic', () {
    Future<void> pumpPage(WidgetTester tester) => pumpLook(
      tester,
      MaterialApp(
        theme: ChimeraTheme.light(),
        home: const TypePeriodicPage(
          catalog: _catalog,
          localeTag: 'en',
          serviceFactory: TypePeriodicService.new,
        ),
      ),
    );

    testWidgets(
      'GivenThePage_WhenDrawn_ThenItsHomeButtonIsStillTheBarsLeading',
      (tester) async {
        await pumpPage(tester);
        final leading = tester.widget<AppBar>(find.byType(AppBar)).leading;

        expect(leading, isA<IconButton>());
        expect((leading! as IconButton).tooltip, 'Chimera');
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byIcon(Icons.home),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('GivenThePage_WhenDrawn_ThenStopStandsApartUnderStart', (
      tester,
    ) async {
      await pumpPage(tester);

      expect(
        tester.getTopLeft(_key('type-periodic-stop')).dy -
            tester.getBottomLeft(_key('type-periodic-start')).dy,
        BifrostSpace.s8,
      );
    });
  });
}
