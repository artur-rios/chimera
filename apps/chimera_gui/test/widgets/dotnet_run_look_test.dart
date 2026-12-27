import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/dotnet_build_page.dart';
import 'package:chimera_gui/dotnet_test_page.dart';
import 'package:chimera_gui/look.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// A compiler line as long as real ones are.
const _compilerLine =
    '/work/src/Chimera.Sample/Program.cs(12,9): error CS0103: The name '
    "'Consol' does not exist in the current context\n";

/// One of the two pages that run a .NET tool and show its console output,
/// as its look test needs it.
final class _RunPage {
  const _RunPage({
    required this.page,
    required this.action,
    required this.first,
    required this.inputs,
    required this.output,
    required this.unsupported,
    this.paths,
  });

  /// The page, [supported] or not, its run failing with [_compilerLine].
  final Widget Function({required bool supported}) page;

  /// The run's button.
  final String action;

  /// The first control of the form.
  final String first;

  /// The page's own inputs.
  final List<String> inputs;

  /// The console output.
  final String output;

  /// The report paths, when the page shows them.
  final String? paths;

  /// The catalog key of the explanation the page shows on the web.
  final String unsupported;
}

/// The two .NET run pages drawn from the shared pieces (plan Task 8): what
/// their behaviour tests (`dotnet_build_test.dart`, `dotnet_test_test.dart`)
/// do not pin.
void main() {
  const catalog = MessageCatalog();

  final pages = <String, _RunPage>{
    'build': _RunPage(
      page: ({required supported}) => DotnetBuildPage(
        catalog: catalog,
        localeTag: 'en',
        supported: supported,
        builder: (request, {cancellation, onDiagnostic}) async {
          onDiagnostic?.call(_compilerLine);
          return const ChimeraFailure<DotnetBuildOutput>(
            kind: FailureKind.processing,
            code: 'dotnet.command-failed',
            messageKey: 'error.dotnet.commandFailed',
            details: <String, Object?>{'exitCode': 1},
          );
        },
      ),
      action: 'dotnet-build',
      first: 'dotnet-source',
      inputs: ['dotnet-source', 'dotnet-solution', 'dotnet-configuration'],
      output: 'dotnet-diagnostics',
      unsupported: 'error.dotnet.unsupported',
    ),
    'test': _RunPage(
      page: ({required supported}) => DotnetTestPage(
        catalog: catalog,
        localeTag: 'en',
        supported: supported,
        tester: (request, {cancellation, onDiagnostic}) async {
          onDiagnostic?.call(_compilerLine);
          return const ChimeraFailure<DotnetTestOutput>(
            kind: FailureKind.processing,
            code: 'dotnet.command-failed',
            messageKey: 'error.dotnet.commandFailed',
            details: <String, Object?>{
              'exitCode': 1,
              'resultsDirectory': '/work/tests/TestResults',
              'reportDirectory': '/work/docs/coverage-report',
            },
          );
        },
      ),
      action: 'dotnet-test',
      first: 'dotnet-test-base',
      inputs: ['dotnet-test-base'],
      output: 'dotnet-test-diagnostics',
      paths: 'dotnet-test-paths',
      unsupported: 'error.dotnet.testUnsupported',
    ),
  };

  for (final MapEntry(key: name, value: run) in pages.entries) {
    Finder control(String key) => find.byKey(Key(key));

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
        home: run.page(supported: supported),
      ),
      size: size,
      textScale: textScale,
      brightness: brightness,
    );

    Future<void> runIt(WidgetTester tester) =>
        tapInView(tester, control(run.action));

    group(name, () {
      for (final brightness in Brightness.values) {
        testWidgets(
          'Given${brightness.name}Theme_WhenThePageIsOpen_ThenItIsAToolPageWhoseRunIsThePrimaryAction',
          (tester) async {
            await pumpPage(tester, brightness: brightness);

            expectToolPage(
              tester,
              submit: control(run.action),
              first: control(run.first),
            );
          },
        );
      }

      testWidgets(
        'GivenARunsOutput_WhenShown_ThenItIsMonoInAResultPanelAndStillSelectable',
        (tester) async {
          await pumpPage(tester);
          await runIt(tester);

          for (final key in [run.output, ?run.paths]) {
            expect(
              find.ancestor(
                of: control(key),
                matching: find.byType(ResultPanel),
              ),
              findsOneWidget,
              reason: key,
            );
            expect(
              find.ancestor(
                of: control(key),
                matching: find.byType(SelectionArea),
              ),
              findsOneWidget,
              reason: key,
            );
            expectMono(tester, control(key));
          }
          expect(find.byType(ResultPanel), findsOneWidget);
        },
      );

      testWidgets('GivenNoRunYet_WhenThePageIsOpen_ThenNoEmptyPanelIsDrawn', (
        tester,
      ) async {
        await pumpPage(tester);

        expect(find.byType(ResultPanel), findsNothing);
        expect(control(run.output), findsOneWidget);
      });

      testWidgets(
        'GivenAWideWindow_WhenARunsOutputIsShown_ThenTheContentKeepsTheReadingWidth',
        (tester) async {
          await pumpPage(tester, size: const Size(1440, 900));
          await runIt(tester);

          expect(
            tester.getSize(control(run.action)).width,
            BifrostSizes.readingMax,
          );
        },
      );

      testWidgets(
        'GivenTheWeb_WhenThePageIsOpen_ThenItsExplanationIsMutedAndTheRunDisabled',
        (tester) async {
          await pumpPage(tester, supported: false);
          final explanation = find.text(catalog.lookup('en', run.unsupported));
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
          expect(
            tester.widget<ElevatedButton>(control(run.action)).onPressed,
            isNull,
          );
        },
      );

      testWidgets('GivenTheInputs_WhenDrawn_ThenTheThemeDrawsTheirOutline', (
        tester,
      ) async {
        await pumpPage(tester);

        expectThemeBorders(tester, {
          for (final input in run.inputs) input: control(input),
        });
      });

      for (final supported in [true, false]) {
        testWidgets(
          'GivenNarrowLargeText_When${supported ? 'ARunsOutputIsShown' : 'RefusedOnTheWeb'}_ThenNothingOverflowsAndItIsReachable',
          (tester) async {
            await pumpPage(
              tester,
              supported: supported,
              size: const Size(320, 568),
              textScale: 2,
            );
            expect(tester.takeException(), isNull);
            if (supported) {
              await runIt(tester);
              await expectReachable(tester, control(run.output));
            }
            await expectReachable(tester, control(run.action));
          },
        );
      }

      testWidgets(
        'GivenATallWindow_WhenARunsOutputIsShown_ThenEveryControlIsWholeAndTheTapTargetGuidelinesPass',
        (tester) async {
          final handle = tester.ensureSemantics();
          try {
            await pumpPage(tester, size: const Size(800, 1200));
            await runIt(tester);

            expectWholeInView(tester, {
              for (final key in [...run.inputs, run.action]) key: control(key),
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
    });
  }
}
