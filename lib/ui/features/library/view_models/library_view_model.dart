import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/library_repository.dart';
import '../../../../domain/models/book.dart';
import '../../../../domain/text_utils.dart';

enum SortMode {
  recent('Agregados recientemente'),
  title('Título (A–Z)'),
  author('Autor (A–Z)');

  const SortMode(this.label);
  final String label;
}

enum LibraryView { collections, books, tags }

/// Estado compartido de la biblioteca: lista, filtros y acciones.
class LibraryViewModel extends ChangeNotifier {
  LibraryViewModel({required LibraryRepository repository})
      : _repo = repository;

  final LibraryRepository _repo;

  bool _loading = true;
  bool get loading => _loading;

  String _query = '';
  String get query => _query;

  String? _collection;
  String? get selectedCollection => _collection;

  String? _tag;
  String? get selectedTag => _tag;

  SortMode _sort = SortMode.recent;
  SortMode get sort => _sort;

  LibraryView _view = LibraryView.books;
  LibraryView get view => _view;

  List<Book> get allBooks => _repo.books;
  List<String> get collections => _repo.collections;

  int get totalCopies => _repo.books.fold(0, (sum, b) => sum + b.copies);

  Map<String, int> get collectionCounts {
    final counts = {for (final c in _repo.collections) c: 0};
    for (final b in _repo.books) {
      counts[b.collection] = (counts[b.collection] ?? 0) + 1;
    }
    return counts;
  }

  Map<String, int> get tagCounts {
    final counts = <String, int>{};
    for (final b in _repo.books) {
      for (final t in b.tags) {
        counts[t] = (counts[t] ?? 0) + 1;
      }
    }
    final keys = counts.keys.toList()..sort((a, b) => foldForSearch(a).compareTo(foldForSearch(b)));
    return {for (final k in keys) k: counts[k]!};
  }

  List<Book> get visibleBooks {
    final q = foldForSearch(_query.trim());
    final list = _repo.books.where((b) {
      if (_collection != null && b.collection != _collection) return false;
      if (_tag != null && !b.tags.contains(_tag)) return false;
      if (q.isEmpty) return true;
      final haystack = foldForSearch([
        b.title,
        b.authorsLabel,
        b.isbn13 ?? '',
        b.isbn10 ?? '',
        b.publisher ?? '',
        b.tags.join(' '),
      ].join(' '));
      return haystack.contains(q);
    }).toList();

    switch (_sort) {
      case SortMode.recent:
        list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
      case SortMode.title:
        list.sort((a, b) => foldForSearch(a.title).compareTo(foldForSearch(b.title)));
      case SortMode.author:
        list.sort((a, b) =>
            foldForSearch(a.authorsLabel).compareTo(foldForSearch(b.authorsLabel)));
    }
    return list;
  }

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    await _repo.load();
    _loading = false;
    notifyListeners();
  }

  /// Vuelve a dibujar después de cambios que llegaron de la nube.
  void refresh() => notifyListeners();

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void selectCollection(String? name) {
    _collection = name;
    _view = LibraryView.books;
    notifyListeners();
  }

  void selectTag(String? tag) {
    _tag = tag;
    _view = LibraryView.books;
    notifyListeners();
  }

  void setSort(SortMode mode) {
    _sort = mode;
    notifyListeners();
  }

  void setView(LibraryView view) {
    _view = view;
    notifyListeners();
  }

  Book? byId(String id) => _repo.byId(id);
  Book? byIsbn(String isbn13) => _repo.byIsbn(isbn13);

  Future<Book> add(Book draft) async {
    final book = await _repo.add(draft);
    notifyListeners();
    return book;
  }

  Future<List<Book>> addAll(Iterable<Book> drafts) async {
    final added = await _repo.addAll(drafts);
    notifyListeners();
    return added;
  }

  Future<void> update(Book book) async {
    await _repo.update(book);
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    notifyListeners();
  }

  Future<void> toggleBookmark(Book book) =>
      update(book.copyWith(bookmarked: !book.bookmarked));

  Future<void> addCopy(Book book) => update(book.copyWith(copies: book.copies + 1));

  Future<void> addCollection(String name) async {
    await _repo.addCollection(name);
    notifyListeners();
  }

  String exportJson() =>
      const JsonEncoder.withIndent('  ').convert(_repo.toJson());

  Future<int> importJson(String text) async {
    final data = Map<String, dynamic>.from(jsonDecode(text) as Map);
    final added = await _repo.importBackup(data);
    notifyListeners();
    return added;
  }

  Future<String> dataFilePath() => _repo.dataFilePath();
}
