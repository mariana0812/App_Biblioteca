import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/library_repository.dart';
import '../../../../domain/models/book.dart';
import '../../../../domain/text_utils.dart';
import '../../../../domain/use_cases/store_stats.dart';
import '../../../../domain/use_cases/wishlist.dart';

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

  /// null = todos los libros que tienes (sin la lista de deseos).
  ReadingStatus? _status;
  ReadingStatus? get statusFilter => _status;

  bool _grid = true;
  bool get gridView => _grid;

  /// Libro abierto en el panel de detalle rápido (escritorio).
  String? _selectedId;
  Book? get selectedBook => _selectedId == null ? null : _repo.byId(_selectedId!);

  /// Libros que tienes (todo menos la lista de deseos).
  List<Book> get ownedBooks => _repo.books.where((b) => b.owned).toList();

  int countFor(ReadingStatus status) =>
      _repo.books.where((b) => b.status == status).length;

  /// Libros leídos sobre los que tienes, para "Mi lectura".
  int get readCount => countFor(ReadingStatus.read);
  int get readThisYear => _repo.books
      .where((b) =>
          b.status == ReadingStatus.read &&
          (b.finishedAt ?? b.updatedAt).year == DateTime.now().year)
      .length;
  double get readRatio =>
      ownedBooks.isEmpty ? 0 : readCount / ownedBooks.length;

  /// Lo pagado por todos los ejemplares con precio registrado.
  double get totalSpent => _repo.books.fold(0.0, (sum, b) {
        final p = b.purchase?.price;
        return p == null ? sum : sum + p * b.copies;
      });

  /// Libros y gasto por tienda.
  List<StoreStat> get stores => storeStats(_repo.books);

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
      if (_status == null ? !b.owned : b.status != _status) return false;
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

  void setStatusFilter(ReadingStatus? status) {
    _status = status;
    _view = LibraryView.books;
    notifyListeners();
  }

  void toggleGrid(bool grid) {
    _grid = grid;
    notifyListeners();
  }

  void selectBook(String? id) {
    _selectedId = id;
    notifyListeners();
  }

  Future<void> setStatus(Book book, ReadingStatus status, {int? progress}) =>
      update(book.withStatus(status, progress: progress));

  void setQuery(String value) {
    final hadText = _query.trim().isNotEmpty;
    _query = value;
    if (value.trim().isEmpty) {
      // Al borrar la búsqueda (con la X, Esc o borrando el texto)
      // se vuelve a la biblioteca normal, con todos los libros.
      if (hadText) _resetFilters();
    } else {
      // Los resultados siempre se ven en la lista de libros.
      _view = LibraryView.books;
    }
    notifyListeners();
  }

  /// Borra la búsqueda y los filtros para volver a ver todos los libros.
  void clearQuery() {
    if (_query.isEmpty) return;
    _query = '';
    _resetFilters();
    notifyListeners();
  }

  void _resetFilters() {
    _collection = null;
    _tag = null;
    _status = null;
    _view = LibraryView.books;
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

  /// El libro con ese ISBN que ya tienes (sin contar la lista de deseos).
  Book? ownedByIsbn(String? isbn13) {
    if (isbn13 == null) return null;
    for (final b in _repo.books) {
      if (b.owned && b.isbn13 == isbn13) return b;
    }
    return null;
  }

  /// Si [bought] es un libro que tienes y estaba en la lista de deseos,
  /// devuelve ese deseo.
  Book? wishFor(Book bought) => bought.owned ? findWish(_repo.books, bought) : null;

  Future<Book> add(Book draft) async {
    final book = await _repo.add(draft);
    notifyListeners();
    return book;
  }

  /// Agrega un libro. Si estaba en la lista de deseos, sale de ahí y queda
  /// en la biblioteca (devuelve true en ese caso).
  Future<bool> addBought(Book draft) async {
    final wish = wishFor(draft);
    if (wish == null) {
      await add(draft);
      return false;
    }
    await update(fulfillWish(wish, draft));
    return true;
  }

  /// Suma ejemplares a un libro que ya tienes. Si además estaba en la lista
  /// de deseos, lo quita de ahí.
  Future<void> addCopies(Book owned, int count) async {
    final wish = wishFor(owned);
    await update(owned.copyWith(copies: owned.copies + count));
    if (wish != null) await delete(wish.id);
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
    if (_selectedId == id) _selectedId = null;
    await _repo.delete(id);
    notifyListeners();
  }

  Future<void> toggleBookmark(Book book) =>
      update(book.copyWith(bookmarked: !book.bookmarked));

  /// Suma una copia; si estaba en la lista de deseos, pasa a la biblioteca.
  Future<void> addCopy(Book book) =>
      book.owned ? addCopies(book, 1) : update(book.withStatus(ReadingStatus.pending));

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
