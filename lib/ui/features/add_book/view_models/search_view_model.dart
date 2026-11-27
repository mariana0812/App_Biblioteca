import 'package:flutter/foundation.dart';

import '../../../../data/repositories/book_lookup_repository.dart';
import '../../../../domain/models/book.dart';

class SearchViewModel extends ChangeNotifier {
  SearchViewModel({required BookLookupRepository lookup}) : _lookup = lookup;

  final BookLookupRepository _lookup;

  bool _loading = false;
  bool get loading => _loading;

  String? _error;
  String? get error => _error;

  List<Book> _results = const [];
  List<Book> get results => _results;

  bool _searched = false;
  bool get searched => _searched;

  int _token = 0;

  Future<void> search(String text) async {
    final query = text.trim();
    if (query.isEmpty) return;
    final token = ++_token;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final found = await _lookup.searchByTitle(query);
      if (token != _token) return;
      _results = found;
    } catch (_) {
      if (token != _token) return;
      _results = const [];
      _error = 'No pude conectarme. Revisa tu conexión a internet.';
    } finally {
      if (token == _token) {
        _loading = false;
        _searched = true;
        notifyListeners();
      }
    }
  }
}
