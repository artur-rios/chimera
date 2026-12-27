import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/update_page.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/confirmation_pins.dart';
import '../support/page_look.dart';

/// The update page's confirmation, pinned as it was before the redesign
/// (plan Task 8, Step 1).
void main() {
  var applied = 0;

  pinConfirmation(
    name: 'update apply',
    pump: (tester, size) async {
      applied = 0;
      await pumpLook(
        tester,
        MaterialApp(
          theme: ChimeraTheme.light(),
          darkTheme: ChimeraTheme.dark(),
          home: UpdatePage(
            catalog: const MessageCatalog(),
            localeTag: 'en',
            checker: () async => ChimeraSuccess<UpdateCheckResult>(
              UpdateCheckResult.available(
                SemanticVersion.parse('1.2.3'),
                ReleaseMetadata(
                  releaseVersion: SemanticVersion.parse('2.0.0'),
                  platform: ReleasePlatform.windows,
                  application: ReleaseApplication.desktop,
                  packageType: ReleasePackageType.installer,
                  downloadUrl: Uri.parse(
                    'https://github.com/artur-rios/chimera/releases/download/'
                    'v2.0.0/chimera-desktop-windows-x64-installer.exe',
                  ),
                  checksum: 'a' * 64,
                ),
              ),
            ),
            applier: (release) async {
              applied++;
              return ChimeraSuccess<UpdateApplyResult>(
                UpdateApplyResult(release: release, restartRequired: true),
              );
            },
          ),
        ),
        size: size,
      );
      await tapInView(tester, find.byKey(const Key('update-check-action')));
    },
    opener: const Key('update-apply-action'),
    cancel: const Key('update-apply-cancel'),
    confirm: const Key('update-apply-confirm'),
    cancelText: 'Cancel',
    confirmText: 'Download and install',
    texts: {
      'Install Chimera 2.0.0?': 1,
      'Chimera will download the installer package, verify SHA-256': 1,
      // The page's button and the confirming button.
      'Download and install': 2,
    },
    nothingDone: () => expect(applied, 0),
  );
}
