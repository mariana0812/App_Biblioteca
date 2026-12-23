import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/library_repository.dart';
import '../../../../data/services/cloud_service.dart';
import '../../../../data/services/local_storage_service.dart';
import '../../../../domain/use_cases/sync_merge.dart';
import '../../library/view_models/library_view_model.dart';

enum SyncStatus { idle, syncing, error }

/// Cuenta en la nube (opcional) y sincronización de la biblioteca.
class AccountViewModel extends ChangeNotifier {
  AccountViewModel({
    required CloudService cloud,
    required LibraryRepository repository,
    required LibraryViewModel library,
    required LocalStorageService sessionStore,
  })  : _cloud = cloud,
        _repo = repository,
        _library = library,
        _sessionStore = sessionStore;

  final CloudService _cloud;
  final LibraryRepository _repo;
  final LibraryViewModel _library;
  final LocalStorageService _sessionStore;

  CloudSession? _session;
  SyncStatus _status = SyncStatus.idle;
  String? _error;
  DateTime? _lastSync;
  Timer? _debounce;
  Timer? _periodic;
  bool _syncing = false;
  bool _syncAgain = false;

  /// Hay un proyecto de Supabase configurado en la app.
  bool get available => _cloud.configured;
  bool get signedIn => _session != null;
  String? get email => _session?.email;
  SyncStatus get status => _status;
  String? get error => _error;
  DateTime? get lastSync => _lastSync;

  Future<void> init() async {
    if (!available) return;
    try {
      final data = await _sessionStore.read();
      if (data != null) _session = CloudSession.fromJson(data);
    } catch (e) {
      debugPrint('No se pudo leer la sesión: $e');
    }
    _repo.onLocalChange = _scheduleSync;
    _periodic = Timer.periodic(const Duration(minutes: 3), (_) => sync());
    notifyListeners();
    if (signedIn) await sync();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _periodic?.cancel();
    super.dispose();
  }

  void _scheduleSync() {
    if (!signedIn) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), sync);
  }

  // ------------------------------------------------------------ Cuenta

  /// Devuelve un mensaje de error, o null si entró.
  Future<String?> signIn(String email, String password) async {
    try {
      final session = await _cloud.signIn(email.trim(), password);
      await _startSession(session);
      return null;
    } on CloudException catch (e) {
      return e.message;
    }
  }

  /// Devuelve (error, aviso). Si la cuenta necesita confirmar el correo,
  /// el aviso lo dice y no se entra todavía.
  Future<({String? error, String? notice})> signUp(
      String email, String password) async {
    try {
      final session = await _cloud.signUp(email.trim(), password);
      if (session == null) {
        return (
          error: null,
          notice: 'Te enviamos un correo para confirmar la cuenta. '
              'Ábrelo y luego vuelve aquí y pulsa "Entrar".',
        );
      }
      await _startSession(session);
      return (error: null, notice: null);
    } on CloudException catch (e) {
      return (error: e.message, notice: null);
    }
  }

  Future<void> _startSession(CloudSession session) async {
    // Datos de otra cuenta en este equipo: se reemplazan por los de esta.
    final owner = _repo.ownerId;
    if (owner != null && owner != session.userId) {
      await _repo.clearLocal();
    }
    // Si no tenían dueño (modo sin cuenta), se suben a esta cuenta.
    await _repo.setOwner(session.userId);
    await _saveSession(session);
    notifyListeners();
    await sync();
  }

  Future<void> _saveSession(CloudSession? session) async {
    _session = session;
    if (session == null) {
      await _sessionStore.delete();
    } else {
      await _sessionStore.write(session.toJson());
    }
  }

  /// Cierra la sesión y deja este equipo sin libros (siguen en la nube).
  /// Si no se pudo sincronizar antes, devuelve el error y no cierra,
  /// a menos que [force] sea true.
  Future<String?> signOut({bool force = false}) async {
    final s = _session;
    if (s == null) return null;
    final ok = await sync();
    if (!ok && !force) return _error;
    await _cloud.signOut(s);
    await _saveSession(null);
    await _repo.clearLocal();
    _status = SyncStatus.idle;
    _error = null;
    _lastSync = null;
    _library.refresh();
    notifyListeners();
    return null;
  }

  /// Sube una portada a la nube y devuelve su enlace.
  Future<String> uploadCover(List<int> bytes, String extension) async {
    if (_session == null) throw CloudException('Inicia sesión para guardar la portada en la nube.');
    final ext = extension.toLowerCase().replaceAll('jpeg', 'jpg');
    final type = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    final name = '${DateTime.now().millisecondsSinceEpoch}.$ext';
    String? url;
    await _withSession((s) async {
      url = await _cloud.uploadCover(s, name, bytes, type);
    });
    return url!;
  }

  // --------------------------------------------------- Sincronización

  /// Sincroniza ahora. Devuelve true si terminó bien.
  Future<bool> sync() async {
    if (_session == null) return false;
    if (_syncing) {
      _syncAgain = true;
      return true;
    }
    _syncing = true;
    _status = SyncStatus.syncing;
    notifyListeners();
    var ok = false;
    try {
      do {
        _syncAgain = false;
        await _withSession(_syncOnce);
      } while (_syncAgain);
      _status = SyncStatus.idle;
      _error = null;
      _lastSync = DateTime.now();
      ok = true;
    } on CloudException catch (e) {
      _status = SyncStatus.error;
      _error = e.message;
    } catch (e) {
      _status = SyncStatus.error;
      _error = 'No se pudo sincronizar: $e';
    } finally {
      _syncing = false;
      notifyListeners();
    }
    return ok;
  }

  /// Ejecuta [action] con una sesión vigente; renueva el token si hace falta.
  Future<void> _withSession(Future<void> Function(CloudSession) action) async {
    var s = _session!;
    if (s.expiringSoon) s = await _refresh(s);
    try {
      await action(s);
    } on CloudException catch (e) {
      if (!e.unauthorized) rethrow;
      await action(await _refresh(s));
    }
  }

  Future<CloudSession> _refresh(CloudSession s) async {
    try {
      final fresh = await _cloud.refresh(s);
      await _saveSession(fresh);
      return fresh;
    } on CloudException catch (e) {
      if (e.status != null && e.status! >= 400 && e.status! < 500) {
        // El token ya no sirve: hay que volver a entrar. Los datos se quedan.
        await _saveSession(null);
        notifyListeners();
        throw CloudException('Tu sesión expiró. Vuelve a iniciar sesión.');
      }
      rethrow;
    }
  }

  Future<void> _syncOnce(CloudSession s) async {
    final remote = await _cloud.fetchBooks(s);
    final remoteCollections = await _cloud.fetchCollections(s);
    final plan = planSync(
      local: _repo.books,
      tombstones: _repo.tombstones,
      remote: remote,
    );
    if (plan.changesRemote) await _cloud.upsertBooks(s, plan.remoteRows());
    await _repo.applySync(plan, remoteCollections: remoteCollections);
    final local = _repo.collections;
    final missing = local.where((c) => !remoteCollections.contains(c));
    if (missing.isNotEmpty) await _cloud.saveCollections(s, local);
    if (plan.changesLocal) _library.refresh();
  }
}
