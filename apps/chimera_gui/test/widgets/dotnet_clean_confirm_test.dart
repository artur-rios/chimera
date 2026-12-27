import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/dotnet_clean_page.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/confirmation_pins.dart';
import '../support/page_look.dart';

final class _Gateway implements DotnetCleanGateway {
  final deleted = <String>[];
  @override
  Future<String> resolveRoot(String? root) async => '/selected/src';
  @override
  Future<List<String>> discover(String root) async => ['$root/Project/bin'];
  @override
  Future<void> validateRoot(String root) async {}
  @override
  Future<void> deleteArtifact(String root, String path) async {
    deleted.add(path);
  }
}

/// The clean page's confirmation, pinned as it was before the redesign
/// (plan Task 8, Step 1).
void main() {
  late _Gateway gateway;

  pinConfirmation(
    name: 'dotnet clean',
    pump: (tester, size) async {
      gateway = _Gateway();
      await pumpLook(
        tester,
        MaterialApp(
          theme: ChimeraTheme.light(),
          darkTheme: ChimeraTheme.dark(),
          home: DotnetCleanPage(
            catalog: const MessageCatalog(),
            localeTag: 'en',
            service: DotnetCleanService(gateway),
          ),
        ),
        size: size,
      );
      await tapInView(tester, find.byKey(const Key('dotnet-clean-preview')));
    },
    opener: const Key('dotnet-clean-delete'),
    cancel: const Key('dotnet-clean-cancel'),
    confirm: const Key('dotnet-clean-confirm'),
    cancelText: 'Cancel',
    confirmText: 'Delete listed directories',
    texts: {
      // The page's button, the title and the confirming button.
      'Delete listed directories': 3,
      // The page's preview and the confirmation's.
      'Selected scope: /selected/src\n/selected/src/Project/bin': 2,
    },
    nothingDone: () => expect(gateway.deleted, isEmpty),
  );
}
