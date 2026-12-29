import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_platform/chimera_platform.dart';
import 'package:material_ui/material_ui.dart';

enum ThemePreferenceStatus { idle, saving, saved, notSaved }

final class ThemePreferenceController extends ChangeNotifier {
  ThemePreferenceController(this._gateway);

  final PreferenceGateway _gateway;

  ThemeMode _mode = ThemeMode.system;
  ThemePreferenceStatus _status = ThemePreferenceStatus.idle;
  Future<void> _pendingWrites = Future<void>.value();
  int _generation = 0;
  bool _disposed = false;

  ThemeMode get mode => _mode;

  ThemePreferenceStatus get status => _status;

  Future<void> restore() async {
    final generation = ++_generation;
    ChimeraResult<String?> result;
    try {
      result = await _gateway.read(PreferenceKey.theme);
    } on Object {
      result = const ChimeraFailure<String?>(
        kind: FailureKind.access,
        code: 'preference_read_failed',
        messageKey: 'error.preference.access',
      );
    }
    if (_disposed || generation != _generation) return;

    result.fold<void>(
      onSuccess: (stored) {
        _mode = switch (stored) {
          'dark' => ThemeMode.dark,
          'light' => ThemeMode.light,
          _ => ThemeMode.system,
        };
        _status = ThemePreferenceStatus.idle;
      },
      onFailure: (_) {
        _mode = ThemeMode.system;
        _status = ThemePreferenceStatus.notSaved;
      },
    );
    notifyListeners();
  }

  Future<void> select(ThemeMode mode) async {
    final generation = ++_generation;
    _mode = mode;
    _status = ThemePreferenceStatus.saving;
    notifyListeners();

    final value = switch (mode) {
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
    };
    final write = _pendingWrites.then((_) => _write(value));
    _pendingWrites = write.then<void>((_) {});
    final result = await write;
    if (_disposed || generation != _generation) return;

    _status = result.fold<ThemePreferenceStatus>(
      onSuccess: (_) => ThemePreferenceStatus.saved,
      onFailure: (_) => ThemePreferenceStatus.notSaved,
    );
    notifyListeners();
  }

  Future<ChimeraResult<void>> _write(String value) async {
    try {
      return await _gateway.write(PreferenceKey.theme, value);
    } on Object {
      return const ChimeraFailure<void>(
        kind: FailureKind.access,
        code: 'preference_write_failed',
        messageKey: 'error.preference.access',
      );
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
