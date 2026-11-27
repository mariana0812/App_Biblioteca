import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../domain/models/book.dart';
import '../services/local_storage_service.dart';

/// Fuente única de verdad de la biblioteca: mantiene los libros en memoria
/// y los guarda en disco después de cada cambio.
class LibraryRepository {
  LibraryRepository({required LocalStorageService storage})
      : _storage = storage;

  final LocalStorageService _storage;
  final _books = <Book>[];
  final _collections = <String>[];
  final _random = Random();
  Future<void> _pendingSave = Future.value();

  List<Book> get books => List.unmodifiable(_books);
  List<String> get collections => List.unmodifiable(_collections);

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
    _syncCollections();
  }

  Map<String, dynamic> toJson() => {
        'version': 1,
        'savedAt': DateTime.now().toIso8601String(),
        'collections': _collections,
        'books': _books.map((b) => b.toJson()).toList(),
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
    final book = draft.copyWith(id: _newId(), addedAt: DateTime.now());
    _books.add(book);
    _syncCollections();
    await _save();
    return book;
  }

  Future<List<Book>> addAll(Iterable<Book> drafts) async {
    final now = DateTime.now();
    final added = [for (final d in drafts) d.copyWith(id: _newId(), addedAt: now)];
    if (added.isEmpty) return added;
    _books.addAll(added);
    _syncCollections();
    await _save();
    return added;
  }

  Future<void> update(Book book) async {
    final i = _books.indexWhere((b) => b.id == book.id);
    if (i < 0) return;
    _books[i] = book;
    _syncCollections();
    await _save();
  }

  Future<void> delete(String id) async {
    _books.removeWhere((b) => b.id == id);
    await _save();
  }

  Future<void> addCollection(String name) async {
    final n = name.trim();
    if (n.isEmpty || _collections.contains(n)) return;
    _collections.add(n);
    await _save();
  }

  /// Agrega los libros de un respaldo que aún no estén (por id o ISBN).
  Future<int> importBackup(Map<String, dynamic> data) async {
    var added = 0;
    for (final raw in (data['books'] as List?) ?? const []) {
      final book = Book.fromJson(Map<String, dynamic>.from(raw as Map));
      final dup = byId(book.id) != null ||
          (book.isbn13 != null && byIsbn(book.isbn13!) != null);
      if (dup) continue;
      _books.add(book.id.isEmpty ? book.copyWith(id: _newId()) : book);
      added++;
    }
    for (final c in (data['collections'] as List?) ?? const []) {
      if (!_collections.contains(c.toString())) _collections.add(c.toString());
    }
    _syncCollections();
    await _save();
    return added;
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
  Future<void> _save() {
    final snapshot = toJson();
    _pendingSave = _pendingSave
        .then((_) => _storage.write(snapshot))
        .catchError((Object e) => debugPrint('Error guardando: $e'));
    return _pendingSave;
  }
}
