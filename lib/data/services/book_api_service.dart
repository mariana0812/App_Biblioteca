import 'dart:convert';

import 'package:http/http.dart' as http;

/// Cliente de Google Books y Open Library. Devuelve el JSON tal cual;
/// el repositorio lo convierte en [Book].
class BookApiService {
  BookApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 15);

  static String openLibraryCoverUrl(String isbn13) =>
      'https://covers.openlibrary.org/b/isbn/$isbn13-L.jpg?default=false';

  Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) return null;
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
  }

  /// `query` puede ser texto libre o `isbn:978...`.
  Future<List<Map<String, dynamic>>> googleBooks(String query,
      {int max = 20}) async {
    final data = await _getJson(Uri.https(
      'www.googleapis.com',
      '/books/v1/volumes',
      {'q': query, 'maxResults': '$max', 'printType': 'books'},
    ));
    final items = data?['items'] as List?;
    return items?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ??
        const [];
  }

  /// Ficha completa de un volumen (trae la descripción entera y las páginas,
  /// que a veces faltan en los resultados de búsqueda).
  Future<Map<String, dynamic>?> googleVolume(String id) =>
      _getJson(Uri.https('www.googleapis.com', '/books/v1/volumes/$id'));

  /// Edición de Open Library por ISBN: páginas, editorial y enlace a la obra.
  Future<Map<String, dynamic>?> openLibraryEdition(String isbn13) =>
      _getJson(Uri.https('openlibrary.org', '/isbn/$isbn13.json'));

  /// Cualquier recurso de Open Library por su clave, p. ej. "/works/OL123W".
  Future<Map<String, dynamic>?> openLibraryKey(String key) =>
      _getJson(Uri.https('openlibrary.org', '$key.json'));

  Future<Map<String, dynamic>?> openLibraryByIsbn(String isbn13) async {
    final data = await _getJson(Uri.https('openlibrary.org', '/api/books', {
      'bibkeys': 'ISBN:$isbn13',
      'format': 'json',
      'jscmd': 'data',
    }));
    final entry = data?['ISBN:$isbn13'];
    return entry is Map ? Map<String, dynamic>.from(entry) : null;
  }

  Future<List<Map<String, dynamic>>> openLibrarySearch(String query) async {
    final data = await _getJson(Uri.https('openlibrary.org', '/search.json', {
      'q': query,
      'limit': '20',
      'fields':
          'title,author_name,isbn,publisher,first_publish_year,number_of_pages_median,cover_i',
    }));
    final docs = data?['docs'] as List?;
    return docs?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ??
        const [];
  }
}
