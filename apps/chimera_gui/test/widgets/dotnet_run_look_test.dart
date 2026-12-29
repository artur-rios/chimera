import 'dart:async';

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

/// What the real core services answer for a run the user cancelled before
/// it began: they return before they touch the runner, the discovery or the
/// workspace, so nothing is run and these stand-ins are never called. The
/// pages treat a cancel as plain by its message key, typed again in each
/// page; the cancelled runs below return these results, so a key the core
/// renames is caught here and not by a status drawn as a failure.
class _NeverCalled extends Fake
    implements NativeCommandRunner, ProjectDiscovery, DotnetTestWorkspace {}

Future<ChimeraResult<DotnetBuildOutput>> _buildCancelledByTheCore() =>
    DotnetBuildService(runner: _NeverCalled(), discovery: _NeverCalled()).build(
      const DotnetBuildRequest(),
      cancellation: OperationCancellation()..cancel(),
    );

Future<ChimeraResult<DotnetTestOutput>> _testCancelledByTheCore() =>
    DotnetTestService(runner: _NeverCalled(), workspace: _NeverCalled()).test(
      const DotnetTestRequest(),
      cancellation: OperationCancellation()..cancel(),
    );

/// One of the two pages that run a .NET tool and show its console output,
/// as its look test needs it.
final class _RunPage {
  const _RunPage({
    required this.page,
    required this.action,
    required this.first,
    required this.inputs,
    required this.output,
    required this.status,
    required this.unsupported,
    this.controls = const {},
    this.paths,
  });

  /// The page, [supported] or not, its run printing [_compilerLine] and then
  /// failing, or succeeding when [succeeds], or ending as the user cancelled
  /// it when [cancels]; with a [gate], the run waits
  /// for it before it ends.
  final Widget Function({
    required bool supported,
    bool succeeds,
    bool cancels,
    Future<void>? gate,
  })
  page;

  /// The run's button.
  final String action;

  /// The first control of the form.
  final String first;

  /// The page's own inputs.
  final List<String> inputs;

  /// The page's other controls, by name (the build's no-restore checkbox,
  /// which has no Key).
  final Map<String, Finder> controls;

  /// The console output.
  final String output;

  /// The run's status line.
  final String status;

  /// The report paths, when the page shows them.
  final String? paths;

  /// The catalog key of the explanation the page shows on the web.
  final String unsupported;
}

/// The two .NET run pages drawn from the shared pieces (plan Task 8): what
/// their behaviour tests (`dotnet_build_test.dart`, `dotnet_test_test.dart`)
/// do not pin.
void main() {
  test(
    'GivenACancelledRun_WhenTheCoreAnswers_ThenItsFailureIsTheCancelCodeAndKey',
    () async {
      final build = await _buildCancelledByTheCore() as ChimeraFailure;
      final test = await _testCancelledByTheCore() as ChimeraFailure;

      expect(
        (build.code, build.messageKey),
        ('dotnet.cancelled', 'error.dotnet.cancelled'),
      );
      expect(
        (test.code, test.messageKey),
        ('dotnet.cancelled', 'error.dotnet.testCancelled'),
      );
    },
  );

  const catalog = MessageCatalog();

  final pages = <String, _RunPage>{
    'build': _RunPage(
      page: ({required supported, succeeds = false, cancels = false, gate}) =>
          DotnetBuildPage(
            catalog: catalog,
            localeTag: 'en',
            supported: supported,
            builder: (request, {cancellation, onDiagnostic}) async {
              onDiagnostic?.call(_compilerLine);
              await gate;
              if (cancels) return _buildCancelledByTheCore();
              if (succeeds) {
                return const ChimeraSuccess<DotnetBuildOutput>(
                  DotnetBuildOutput(
                    solution: '/work/src/Chimera.sln',
                    configurations: ['Debug', 'Release'],
                    diagnostics: '',
                  ),
                );
              }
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
      status: 'dotnet-status',
      unsupported: 'error.dotnet.unsupported',
      controls: {'no-restore': find.byType(CheckboxListTile)},
    ),
    'test': _RunPage(
      page: ({required supported, succeeds = false, cancels = false, gate}) =>
          DotnetTestPage(
            catalog: catalog,
            localeTag: 'en',
            supported: supported,
            tester: (request, {cancellation, onDiagnostic}) async {
              onDiagnostic?.call(_compilerLine);
              await gate;
              if (cancels) return _testCancelledByTheCore();
              if (succeeds) {
                return const ChimeraSuccess<DotnetTestOutput>(
                  DotnetTestOutput(
                    resultsDirectory: '/work/tests/TestResults',
                    reportDirectory: '/work/docs/coverage-report',
                    projectsTested: 1,
                    noTests: false,
                  ),
                );
              }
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
      status: 'dotnet-test-status',
      paths: 'dotnet-test-paths',
      unsupported: 'error.dotnet.testUnsupported',
    ),
  };

  for (final MapEntry(key: name, value: run) in pages.entries) {
    Finder control(String key) => find.byKey(Key(key));

    Future<void> pumpPage(
      WidgetTester tester, {
      bool supported = true,
      bool succeeds = false,
      bool cancels = false,
      Future<void>? gate,
      Size size = const Size(768, 1024),
      double textScale = 1,
      Brightness brightness = Brightness.light,
    }) => pumpLook(
      tester,
      MaterialApp(
        theme: ChimeraTheme.light(),
        darkTheme: ChimeraTheme.dark(),
        home: run.page(
          supported: supported,
          succeeds: succeeds,
          cancels: cancels,
          gate: gate,
        ),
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

      for (final brightness in Brightness.values) {
        testWidgets(
          'Given${brightness.name}ThemeAndAFailedRun_WhenItEnds_ThenItsStatusIsAFailureLineAroundTheLiveText',
          (tester) async {
            await pumpPage(tester, brightness: brightness);
            await runIt(tester);
            final status = control(run.status);

            expectFailureLine(tester, status);
            expect(
              find.ancestor(
                of: find.ancestor(
                  of: status,
                  matching: find.byWidgetPredicate(
                    (widget) =>
                        widget is Semantics &&
                        widget.properties.liveRegion == true,
                  ),
                ),
                matching: statusLines(StatusKind.failure),
              ),
              findsOneWidget,
              reason: 'the line wraps the live region, which keeps its text',
            );
          },
        );
      }

      for (final brightness in Brightness.values) {
        testWidgets(
          'Given${brightness.name}ThemeAndACancelledRun_WhenItEnds_ThenItsStatusStaysAPlainLineInTheBodyColour',
          (tester) async {
            await pumpPage(tester, cancels: true, brightness: brightness);
            await runIt(tester);
            final status = control(run.status);
            final drawn = tester
                .widget<RichText>(
                  find.descendant(of: status, matching: find.byType(RichText)),
                )
                .text
                .style!
                .color;

            expect(status, findsOneWidget);
            expect(markedLinesAbove(status), findsNothing);
            expect(find.byIcon(Icons.error_outline), findsNothing);
            expect(
              drawn,
              Theme.of(tester.element(status)).textTheme.bodyMedium!.color,
              reason: 'the body colour, not the error colour',
            );
          },
        );
      }

      testWidgets(
        'GivenARunInProgressThenSucceeding_WhenShown_ThenItsStatusStaysPlain',
        (tester) async {
          final gate = Completer<void>();
          await pumpPage(tester, succeeds: true, gate: gate.future);
          await tester.ensureVisible(control(run.action));
          await tester.tap(control(run.action));
          await tester.pump();

          void expectPlain(String state) {
            expect(control(run.status), findsOneWidget, reason: state);
            expect(
              markedLinesAbove(control(run.status)),
              findsNothing,
              reason: state,
            );
          }

          expectPlain('in progress');
          gate.complete();
          await tester.pumpAndSettle();
          expectPlain('succeeded');
        },
      );

      testWidgets(
        'GivenARunInProgressThenFailing_WhenItEnds_ThenItsStatusKeepsItsElementAndSemanticsNode',
        (tester) async {
          final semantics = tester.ensureSemantics();
          final gate = Completer<void>();
          await pumpPage(tester, gate: gate.future);
          await tester.ensureVisible(control(run.action));
          await tester.tap(control(run.action));
          await tester.pump();
          final status = control(run.status);
          final live = find
              .ancestor(
                of: status,
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Semantics &&
                      widget.properties.liveRegion == true,
                ),
              )
              .first;
          final running = live.evaluate().single;
          final node = tester.getSemantics(status).id;

          gate.complete();
          await tester.pumpAndSettle();

          expectFailureLine(tester, status);
          expect(live.evaluate().single, same(running), reason: 'element');
          expect(tester.getSemantics(status).id, node, reason: 'node');
          expect(
            tester.getSemantics(status).label,
            tester.widget<Text>(status).data,
            reason: 'the live region reads the new status',
          );
          semantics.dispose();
        },
      );

      testWidgets(
        'GivenARunInProgress_WhenItsStatusIsPlain_ThenTheLineIsTheTextAloneAcrossTheColumn',
        (tester) async {
          final gate = Completer<void>();
          await pumpPage(tester, succeeds: true, gate: gate.future);
          await tester.ensureVisible(control(run.action));
          await tester.tap(control(run.action));
          await tester.pump();
          final status = control(run.status);
          final text = tester.getRect(status);
          final action = tester.getRect(control(run.action));
          final column = tester.getRect(
            find.ancestor(of: status, matching: find.byType(Column)).first,
          );

          expect(text.left, action.left, reason: 'no glyph or gap before it');
          expect(text.right, action.right, reason: 'as wide as the column');
          expect(text.left, column.left);
          expect(text.right, column.right);
          expect(
            find.descendant(
              of: find.ancestor(of: status, matching: find.byType(Row)).first,
              matching: find.byType(Icon),
            ),
            findsNothing,
            reason: 'a plain line draws no glyph',
          );
          gate.complete();
          await tester.pumpAndSettle();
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
              for (final key in [
                ...run.inputs,
                run.action,
                run.status,
                run.output,
                ?run.paths,
              ])
                key: control(key),
              ...run.controls,
              'result': find.byType(ResultPanel),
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
