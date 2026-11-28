import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../domain/models/book.dart';
import '../../domain/use_cases/sync_merge.dart';
import '../services/local_storage_service.dart';

/// Fuente única de verdad de la biblioteca: mantiene los libros en memoria
/// y los guarda en disco después de cada cambio.
class LibraryRepository {
  LibraryRepository({required LocalStorageService storage})
      : _storage = storage;

  final LocalStorageService _storage;
  final _books = <Book>[];
  final _collections = <String>[];

  /// Libros borrados en este equipo (id -> cuándo), para avisarle a la nube.
  final _tombstones = <String, DateTime>{};
  String? _ownerId;
  final _random = Random();
  Future<void> _pendingSave = Future.value();

  /// Se llama después de cada cambio hecho por la persona (no por la
  /// sincronización). La cuenta lo usa para subir los cambios.
  VoidCallback? onLocalChange;

  List<Book> get books => List.unmodifiable(_books);
  List<String> get collections => List.unmodifiable(_collections);
  Map<String, DateTime> get tombstones => Map.unmodifiable(_tombstones);

  /// Cuenta a la que pertenecen los datos de este equipo (null = sin cuenta).
  String? get ownerId => _ownerId;

  Future<void> load() async {
    Map<String, dynamic>? data;
    try {
      data = await _storage.read();
    } catch (e) {
      debugPrint('No se pudo leer la biblioteca, uso la copia: $e');
      try {
        data = await _storage.readBackup();
      } catch (e) {
        debugPrint('Tampoco se pudo leer la copia: $e');
      }
    }
    _books
      ..clear()
      ..addAll(((data?['books'] as List?) ?? const [])
          .map((e) => Book.fromJson(Map<String, dynamic>.from(e as Map))));
    _collections
      ..clear()
      ..addAll(((data?['collections'] as List?) ?? const [])
          .map((e) => e.toString()));
    _tombstones.clear();
    for (final raw in (data?['deleted'] as List?) ?? const []) {
      final m = Map<String, dynamic>.from(raw as Map);
      final at = DateTime.tryParse((m['at'] as String?) ?? '');
      if (m['id'] is String && at != null) _tombstones[m['id'] as String] = at;
    }
    _ownerId = data?['ownerId'] as String?;
    _syncCollections();
  }

  Map<String, dynamic> toJson() => {
        'version': 2,
        'savedAt': DateTime.now().toIso8601String(),
        if (_ownerId != null) 'ownerId': _ownerId,
        'collections': _collections,
        'books': _books.map((b) => b.toJson()).toList(),
        'deleted': [
          for (final e in _tombstones.entries)
            {'id': e.key, 'at': e.value.toUtc().toIso8601String()},
        ],
      };

  Book? byId(String id) {
    for (final b in _books) {
      if (b.id == id) return b;
    }
    return null;
  }

  Book? byIsbn(String isbn13) {
    for (final b in _books) {
      if (b.isbn13 == isbn13) return b;
    }
    return null;
  }

  Future<Book> add(Book draft) async {
    final now = DateTime.now();
    final book = draft.copyWith(id: _newId(), addedAt: now, updatedAt: now);
    _books.add(book);
    _syncCollections();
    await _save(local: true);
    return book;
  }

  Future<List<Book>> addAll(Iterable<Book> drafts) async {
    final now = DateTime.now();
    final added = [
      for (final d in drafts)
        d.copyWith(id: _newId(), addedAt: now, updatedAt: now),
    ];
    if (added.isEmpty) return added;
    _books.addAll(added);
    _syncCollections();
    await _save(local: true);
    return added;
  }

  Future<void> update(Book book) async {
    final i = _books.indexWhere((b) => b.id == book.id);
    if (i < 0) return;
    _books[i] = book.copyWith(updatedAt: DateTime.now());
    _syncCollections();
    await _save(local: true);
  }

  Future<void> delete(String id) async {
    _books.removeWhere((b) => b.id == id);
    _tombstones[id] = DateTime.now();
    await _save(local: true);
  }

  Future<void> addCollection(String name) async {
    final n = name.trim();
    if (n.isEmpty || _collections.contains(n)) return;
    _collections.add(n);
    await _save(local: true);
  }

  /// Agrega los libros de un respaldo que aún no estén (por id o ISBN).
  Future<int> importBackup(Map<String, dynamic> data) async {
    var added = 0;
    final now = DateTime.now();
    for (final raw in (data['books'] as List?) ?? const []) {
      final book = Book.fromJson(Map<String, dynamic>.from(raw as Map));
      final dup = byId(book.id) != null ||
          (book.isbn13 != null && byIsbn(book.isbn13!) != null);
      if (dup) continue;
      _books.add(book.copyWith(
        id: book.id.isEmpty ? _newId() : null,
        updatedAt: now,
      ));
      _tombstones.remove(book.id);
      added++;
    }
    for (final c in (data['collections'] as List?) ?? const []) {
      if (!_collections.contains(c.toString())) _collections.add(c.toString());
    }
    _syncCollections();
    await _save(local: true);
    return added;
  }

  // ------------------------------------------------- Sincronización

  /// Aplica lo que llegó de la nube, sin marcarlo como cambio local.
  Future<void> applySync(
    SyncPlan plan, {
    List<String> remoteCollections = const [],
  }) async {
    for (final id in plan.remove) {
      _books.removeWhere((b) => b.id == id);
    }
    for (final book in plan.apply) {
      final i = _books.indexWhere((b) => b.id == book.id);
      if (i >= 0) {
        // Si se editó aquí mientras se sincronizaba, gana lo de aquí.
        if (!_books[i].updatedAt.isAfter(book.updatedAt)) _books[i] = book;
      } else {
        _books.add(book);
      }
    }
    plan.resolvedTombstones.forEach(_tombstones.remove);
    for (final c in remoteCollections) {
      if (!_collections.contains(c)) _collections.add(c);
    }
    _syncCollections();
    await _save();
  }

  /// Marca a qué cuenta pertenecen los datos de este equipo.
  Future<void> setOwner(String? userId) async {
    _ownerId = userId;
    await _save();
  }

  /// Borra la biblioteca de este equipo (al cerrar sesión o cambiar de
  /// cuenta). Los libros siguen guardados en la nube.
  Future<void> clearLocal() async {
    _books.clear();
    _collections.clear();
    _tombstones.clear();
    _ownerId = null;
    _syncCollections();
    await _save();
  }

  Future<String> dataFilePath() async => (await _storage.file()).path;

  void _syncCollections() {
    if (_collections.isEmpty) _collections.add(Book.defaultCollection);
    for (final b in _books) {
      if (!_collections.contains(b.collection)) _collections.add(b.collection);
    }
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_random.nextInt(1 << 30).toRadixString(36)}';

  /// Encadena las escrituras para que nunca se pisen entre sí.
  Future<void> _save({bool local = false}) {
    final snapshot = toJson();
    _pendingSave = _pendingSave
        .then((_) => _storage.write(snapshot))
        .catchError((Object e) => debugPrint('Error guardando: $e'));
    if (local) onLocalChange?.call();
    return _pendingSave;
  }
}
