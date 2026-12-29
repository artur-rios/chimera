import 'dart:async';

import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_gui/shared_preferences_gateway.dart';
import 'package:chimera_gui/theme_preferences.dart';
import 'package:chimera_platform/chimera_platform.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SharedPreferencesPreferenceGateway', () {
    test(
      'GivenApprovedPreferenceKeys_WhenReadAndWritten_ThenExactKeysAreUsed',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'theme': 'dark',
          'language': 'pt-BR',
          'unrelated': 'preserved',
        });
        final gateway = SharedPreferencesPreferenceGateway();

        final read = await gateway.read(PreferenceKey.theme);
        final write = await gateway.write(PreferenceKey.theme, 'light');
        final preferences = await SharedPreferences.getInstance();

        expect(read, isA<ChimeraSuccess<String?>>());
        expect((read as ChimeraSuccess<String?>).value, 'dark');
        expect(write, isA<ChimeraSuccess<void>>());
        expect(preferences.getString('theme'), 'light');
        expect(preferences.getString('language'), 'pt-BR');
        expect(preferences.getString('unrelated'), 'preserved');
      },
    );

    test('GivenUnavailableStorage_WhenReadOrWritten_ThenRedactedAccessFailuresReturn', () async {
      final gateway = SharedPreferencesPreferenceGateway(
        load: () => Future<SharedPreferences>.error(StateError('secret')),
      );

      final read = await gateway.read(PreferenceKey.theme);
      final write = await gateway.write(PreferenceKey.theme, 'dark');

      expect(
        read,
        isA<ChimeraFailure<String?>>()
            .having((failure) => failure.kind, 'kind', FailureKind.access)
            .having((failure) => failure.code, 'code', 'preference_read_failed')
            .having((failure) => failure.details, 'details', isEmpty),
      );
      expect(
        write,
        isA<ChimeraFailure<void>>()
            .having((failure) => failure.kind, 'kind', FailureKind.access)
            .having(
              (failure) => failure.code,
              'code',
              'preference_write_failed',
            )
            .having((failure) => failure.details, 'details', isEmpty),
      );
    });
  });

  group('ThemePreferenceController', () {
    test('GivenNewController_WhenNotRestored_ThenSystemModeApplies', () {
      final controller = ThemePreferenceController(_FakePreferenceGateway());

      expect(controller.mode, ThemeMode.system);
      expect(controller.status, ThemePreferenceStatus.idle);
      controller.dispose();
    });

    test(
      'GivenMissingOrInvalidPreference_WhenRestored_ThenSystemDefaultRemains',
      () async {
        for (final stored in <String?>[null, '', 'system', 'DARK']) {
          final controller = ThemePreferenceController(
            _FakePreferenceGateway(stored: stored),
          );

          await controller.restore();

          expect(controller.mode, ThemeMode.system);
          expect(controller.status, ThemePreferenceStatus.idle);
          controller.dispose();
        }
      },
    );

    test(
      'GivenCanonicalPreference_WhenRestored_ThenStoredThemeIsApplied',
      () async {
        final dark = ThemePreferenceController(
          _FakePreferenceGateway(stored: 'dark'),
        );
        final light = ThemePreferenceController(
          _FakePreferenceGateway(stored: 'light'),
        );

        await dark.restore();
        await light.restore();

        expect(dark.mode, ThemeMode.dark);
        expect(light.mode, ThemeMode.light);
      },
    );

    test('GivenStoredSystem_WhenRestored_ThenSystemIsApplied', () async {
      final system = ThemePreferenceController(
        _FakePreferenceGateway(stored: 'system'),
      );
      await system.restore();

      expect(system.mode, ThemeMode.system);
      expect(system.status, ThemePreferenceStatus.idle);
    });

    test(
      'GivenReadFailure_WhenRestored_ThenSystemAndUnavailableStatusRemain',
      () async {
        final controller = ThemePreferenceController(
          _FakePreferenceGateway(readFails: true),
        );

        await controller.restore();

        expect(controller.mode, ThemeMode.system);
        expect(controller.status, ThemePreferenceStatus.notSaved);
      },
    );

    test('GivenSelection_WhenWritePending_ThenThemeAppliesImmediatelyAndSavesCanonicalValue', () async {
      final pending = Completer<ChimeraResult<void>>();
      final gateway = _FakePreferenceGateway(pendingWrite: pending);
      final controller = ThemePreferenceController(gateway);

      final selection = controller.select(ThemeMode.dark);

      expect(controller.mode, ThemeMode.dark);
      expect(controller.status, ThemePreferenceStatus.saving);
      await Future<void>.delayed(Duration.zero);
      expect(gateway.writes, <String>['dark']);

      pending.complete(const ChimeraSuccess<void>(null));
      await selection;
      expect(controller.status, ThemePreferenceStatus.saved);
    });

    test(
      'GivenDarkRestored_WhenSystemSelected_ThenSystemAppliesAndIsSaved',
      () async {
        final gateway = _FakePreferenceGateway(stored: 'dark');
        final controller = ThemePreferenceController(gateway);
        await controller.restore();

        final selection = controller.select(ThemeMode.system);

        expect(controller.mode, ThemeMode.system);
        expect(controller.status, ThemePreferenceStatus.saving);
        await selection;
        expect(gateway.writes, <String>['system']);
        expect(controller.mode, ThemeMode.system);
        expect(controller.status, ThemePreferenceStatus.saved);
      },
    );

    test('GivenWriteFailure_WhenSystemSelected_ThenSessionSystemRemainsAndNotSavedIsReported', () async {
      final gateway = _FakePreferenceGateway(writeFails: true);
      final controller = ThemePreferenceController(gateway);

      await controller.select(ThemeMode.system);

      expect(gateway.writes, <String>['system']);
      expect(controller.mode, ThemeMode.system);
      expect(controller.status, ThemePreferenceStatus.notSaved);
    });

    test('GivenWriteFailure_WhenSelected_ThenSessionThemeRemainsAndNotSavedIsReported', () async {
      final controller = ThemePreferenceController(
        _FakePreferenceGateway(writeFails: true),
      );

      await controller.select(ThemeMode.dark);

      expect(controller.mode, ThemeMode.dark);
      expect(controller.status, ThemePreferenceStatus.notSaved);
    });

    test(
      'GivenNewerSelection_WhenOlderReadOrWriteCompletes_ThenNewestStateWins',
      () async {
        final read = Completer<ChimeraResult<String?>>();
        final firstWrite = Completer<ChimeraResult<void>>();
        final gateway = _FakePreferenceGateway(
          pendingRead: read,
          pendingWrite: firstWrite,
        );
        final controller = ThemePreferenceController(gateway);

        final restore = controller.restore();
        final darkSelection = controller.select(ThemeMode.dark);
        gateway.pendingWrite = null;
        final lightSelection = controller.select(ThemeMode.light);
        read.complete(const ChimeraSuccess<String?>('dark'));
        firstWrite.complete(
          const ChimeraFailure<void>(
            kind: FailureKind.access,
            code: 'late_failure',
            messageKey: 'error.preference.access',
          ),
        );
        await restore;
        await darkSelection;
        await lightSelection;

        expect(controller.mode, ThemeMode.light);
        expect(controller.status, ThemePreferenceStatus.saved);
        expect(gateway.writes, <String>['dark', 'light']);
      },
    );

    test(
      'GivenRapidSelections_WhenOlderWriteCompletes_ThenLatestValuePersists',
      () async {
        final gateway = _OutOfOrderPreferenceGateway();
        final controller = ThemePreferenceController(gateway);

        final darkSelection = controller.select(ThemeMode.dark);
        final lightSelection = controller.select(ThemeMode.light);
        await Future<void>.delayed(Duration.zero);
        gateway.firstWrite.complete();
        await Future.wait(<Future<void>>[darkSelection, lightSelection]);

        expect(gateway.writes, <String>['dark', 'light']);
        expect(gateway.stored, 'light');
        expect(controller.mode, ThemeMode.light);
        expect(controller.status, ThemePreferenceStatus.saved);
      },
    );

    test('GivenPendingRestore_WhenControllerDisposed_ThenCompletionIsIgnoredSafely', () async {
      final read = Completer<ChimeraResult<String?>>();
      final controller = ThemePreferenceController(
        _FakePreferenceGateway(pendingRead: read),
      );
      final restore = controller.restore();

      controller.dispose();
      read.complete(const ChimeraSuccess<String?>('dark'));

      await expectLater(restore, completes);
    });
  });
}

final class _OutOfOrderPreferenceGateway implements PreferenceGateway {
  final Completer<void> firstWrite = Completer<void>();
  final List<String> writes = <String>[];
  String? stored;

  @override
  Future<ChimeraResult<String?>> read(PreferenceKey key) async =>
      ChimeraSuccess<String?>(stored);

  @override
  Future<ChimeraResult<void>> write(PreferenceKey key, String value) async {
    writes.add(value);
    if (writes.length == 1) await firstWrite.future;
    stored = value;
    return const ChimeraSuccess<void>(null);
  }
}

final class _FakePreferenceGateway implements PreferenceGateway {
  _FakePreferenceGateway({
    this.stored,
    this.readFails = false,
    this.writeFails = false,
    this.pendingRead,
    this.pendingWrite,
  });

  final String? stored;
  final bool readFails;
  final bool writeFails;
  final Completer<ChimeraResult<String?>>? pendingRead;
  Completer<ChimeraResult<void>>? pendingWrite;
  final List<String> writes = <String>[];

  @override
  Future<ChimeraResult<String?>> read(PreferenceKey key) async {
    expect(key, PreferenceKey.theme);
    if (pendingRead case final pending?) return pending.future;
    if (readFails) {
      return const ChimeraFailure<String?>(
        kind: FailureKind.access,
        code: 'read_failed',
        messageKey: 'error.preference.access',
      );
    }
    return ChimeraSuccess<String?>(stored);
  }

  @override
  Future<ChimeraResult<void>> write(PreferenceKey key, String value) async {
    expect(key, PreferenceKey.theme);
    writes.add(value);
    if (pendingWrite case final pending?) return pending.future;
    if (writeFails) {
      return const ChimeraFailure<void>(
        kind: FailureKind.access,
        code: 'write_failed',
        messageKey: 'error.preference.access',
      );
    }
    return const ChimeraSuccess<void>(null);
  }
}
