import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/chimera_theme.dart';
import 'package:chimera_gui/dotnet_clean_page.dart';
import 'package:chimera_gui/update_page.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'page_look.dart';

/// The two pages whose confirmations are pinned (plan Task 8), each pumped
/// to where its confirming button shows: the clean page with a preview, the
/// update page with a release found. Shared by the pins at their two
/// windows (`dotnet_clean_confirm_test.dart`, `update_apply_confirm_test.dart`)
/// and at the narrowest one (`confirmations_narrow_test.dart`).

final class _CleanGateway implements DotnetCleanGateway {
  _CleanGateway(this.projects);

  /// How many projects' bin directories the scan finds.
  final int projects;
  final deleted = <String>[];
  @override
  Future<String> resolveRoot(String? root) async => '/selected/src';
  @override
  Future<List<String>> discover(String root) async => [
    if (projects == 1)
      '$root/Project/bin'
    else
      for (var project = 1; project <= projects; project++)
        '$root/Project$project/bin',
  ];
  @override
  Future<void> validateRoot(String root) async {}
  @override
  Future<void> deleteArtifact(String root, String path) async {
    deleted.add(path);
  }
}

/// The clean page with a preview of [projects] projects' bin directories.
final class CleanConfirmationPage {
  _CleanGateway _gateway = _CleanGateway(1);

  /// The directories deleted since the last [pump].
  List<String> get deleted => _gateway.deleted;

  Future<void> pump(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
    int projects = 1,
  }) async {
    _gateway = _CleanGateway(projects);
    await pumpLook(
      tester,
      MaterialApp(
        theme: ChimeraTheme.light(),
        darkTheme: ChimeraTheme.dark(),
        home: DotnetCleanPage(
          catalog: const MessageCatalog(),
          localeTag: 'en',
          service: DotnetCleanService(_gateway),
        ),
      ),
      size: size,
      textScale: textScale,
    );
    await tapInView(tester, find.byKey(const Key('dotnet-clean-preview')));
  }
}

/// The update page with release 2.0.0 found, its installer's SHA-256 64
/// characters long.
final class UpdateConfirmationPage {
  /// How many times the update was applied since the last [pump].
  int applied = 0;

  Future<void> pump(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
  }) async {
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
      textScale: textScale,
    );
    await tapInView(tester, find.byKey(const Key('update-check-action')));
  }
}
