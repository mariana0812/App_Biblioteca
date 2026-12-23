import 'package:flutter/foundation.dart';

import '../../../../data/services/local_storage_service.dart';

/// Cómo se ve la app: claro, oscuro o como el sistema.
enum AppearanceMode {
  system('Automático'),
  light('Claro'),
  dark('Oscuro');

  const AppearanceMode(this.label);
  final String label;
}

/// Guarda en este equipo el modo elegido (preferencias.json).
class AppearanceViewModel extends ChangeNotifier {
  AppearanceViewModel({required LocalStorageService store}) : _store = store;

  final LocalStorageService _store;

  AppearanceMode _mode = AppearanceMode.system;
  AppearanceMode get mode => _mode;

  Future<void> load() async {
    try {
      final data = await _store.read();
      final name = data?['apariencia'] as String?;
      _mode = AppearanceMode.values.firstWhere(
        (m) => m.name == name,
        orElse: () => AppearanceMode.system,
      );
    } catch (e) {
      debugPrint('No se pudieron leer las preferencias: $e');
    }
  }

  Future<void> setMode(AppearanceMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    try {
      final data = await _store.read() ?? <String, dynamic>{};
      await _store.write({...data, 'apariencia': mode.name});
    } catch (e) {
      debugPrint('No se pudo guardar la apariencia: $e');
    }
  }
}
