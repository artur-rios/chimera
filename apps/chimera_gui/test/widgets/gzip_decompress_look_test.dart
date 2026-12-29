import 'dart:convert';
import 'dart:io';

import 'package:chimera_gui/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/page_look.dart';

/// The gzip decompression page drawn from the shared pieces (plan Task 6): what
/// its behaviour tests (`gzip_decompress_test.dart`) do not pin.
void main() {
  Finder control(String name) => find.byKey(Key('gzip-decompress-$name'));

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(768, 1024),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    bool failing = false,
  }) => pumpLook(
    tester,
    failing
        ? ChimeraApp(
            initialLocation: '/gzip/decompress',
            gzipDecompressFilePicker: () async => gzip.encode(const [255, 128]),
          )
        : ChimeraApp(
            initialLocation: '/gzip/decompress',
            gzipDecompressFilePicker: () async =>
                gzip.encode(utf8.encode('Chimera toolbox')),
          ),
    size: size,
    textScale: textScale,
    brightness: brightness,
  );

  Future<void> showResult(WidgetTester tester) async {
    await tapInView(tester, control('file'));
    await tapInView(tester, control('submit'));
  }

  Future<void> showFailure(WidgetTester tester) async {
    await tapInView(tester, control('file'));
    await tapInView(tester, control('submit'));
  }

  for (final brightness in Brightness.values) {
    testWidgets(
      'Given${brightness.name}Theme_WhenThePageIsOpen_ThenItIsAToolPageWhoseSubmitIsThePrimaryAction',
      (tester) async {
        await pumpPage(tester, brightness: brightness);

        expectToolPage(
          tester,
          submit: control('submit'),
          first: control('file'),
        );
      },
    );
  }

  testWidgets(
    'GivenAResult_WhenItIsShown_ThenItSitsInAResultPanelUnderItsHeading',
    (tester) async {
      await pumpPage(tester);
      await showResult(tester);

      expectInPanel(tester, region: control('result'), output: control('text'));
      expectHeadingGap(
        tester,
        find
            .descendant(of: control('result'), matching: find.byType(Text))
            .at(1),
      );
    },
  );

  testWidgets(
    'GivenAFailure_WhenItIsShown_ThenItIsAFailureLineAroundThePagesOwnWords',
    (tester) async {
      await pumpPage(tester, failing: true);
      await showFailure(tester);

      expectFailureLine(tester, control('error'));
    },
  );

  for (final state in ['result', 'failure']) {
    testWidgets(
      'GivenNarrowLargeText_WhenThe${state}IsShown_ThenNothingOverflowsAndItIsReachable',
      (tester) async {
        await pumpPage(
          tester,
          size: const Size(320, 568),
          textScale: 2,
          failing: state == 'failure',
        );
        if (state == 'result') {
          await showResult(tester);
          await expectReachable(tester, control('save'));
          await expectReachable(tester, control('text'));
        } else {
          await showFailure(tester);
          await expectReachable(tester, control('error'));
        }
      },
    );
  }
}
