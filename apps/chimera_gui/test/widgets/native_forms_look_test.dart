import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/dotnet_clean_page.dart';
import 'package:chimera_gui/look.dart';
import 'package:chimera_gui/result_panel.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

const _catalog = MessageCatalog();

/// One native form, as its look test needs it.
final class _Form {
  const _Form({
    required this.page,
    required this.action,
    required this.first,
    required this.inputs,
    required this.showResult,
    required this.result,
    this.maxWidth = 720,
    this.unsupported,
    this.refusedAction = _Refused.disabled,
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

  /// The page's width cap.
  final double maxWidth;

  /// The catalog key of the explanation the page shows on the web, when it
  /// shows one before any action.
  final String? unsupported;

  /// What the page does with its action on the web.
  final _Refused refusedAction;
}

enum _Refused { disabled, absent }

final class _CleanGateway implements DotnetCleanGateway {
  @override
  Future<String> resolveRoot(String? root) async => '/work/src';
  @override
  Future<List<String>> discover(String root) async => [
    '$root/Chimera.Sample/bin',
    '$root/Chimera.Sample/obj',
  ];
  @override
  Future<void> validateRoot(String root) async {}
  @override
  Future<void> deleteArtifact(String root, String path) async {}
}

Finder _key(String key) => find.byKey(Key(key));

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
      maxWidth: 800,
      unsupported: 'dotnetClean.unsupported',
      refusedAction: _Refused.absent,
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

            expectToolPage(tester, submit: form.action, first: form.first);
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

            expectWholeInView(tester, {...form.inputs, 'action': form.action});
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
}
