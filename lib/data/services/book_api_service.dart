import 'dart:convert';

import 'package:http/http.dart' as http;

/// Cliente de las fuentes abiertas de datos de libros: Google Books,
/// Open Library, Wikipedia y el Internet Archive. Devuelve el JSON tal cual;
/// el repositorio lo convierte en [Book].
class BookApiService {
  BookApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 15);

  static String openLibraryCoverUrl(String isbn13) =>
      'https://covers.openlibrary.org/b/isbn/$isbn13-L.jpg?default=false';

  /// Wikipedia y el Internet Archive piden que las apps se identifiquen.
  static const _headers = {
    'User-Agent': 'MiBiblioteca/0.1 (app personal; github.com/mariana0812/App_Biblioteca)',
    'Api-User-Agent': 'MiBiblioteca/0.1 (github.com/mariana0812/App_Biblioteca)',
  };

  Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    final res = await _client.get(uri, headers: _headers).timeout(_timeout);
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

  /// Busca en Wikipedia (en [lang]) y trae, de cada página encontrada,
  /// la introducción en texto plano, la descripción corta y la imagen.
  Future<List<Map<String, dynamic>>> wikipediaSearch(String query,
      {String lang = 'es', int max = 4}) async {
    final data = await _getJson(Uri.https('$lang.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'format': 'json',
      'formatversion': '2',
      'generator': 'search',
      'gsrsearch': query,
      'gsrlimit': '$max',
      'gsrnamespace': '0',
      'prop': 'extracts|pageimages|description',
      'exintro': '1',
      'explaintext': '1',
      'exlimit': '$max',
      'piprop': 'original',
      'redirects': '1',
    }));
    final pages = (data?['query'] as Map?)?['pages'] as List?;
    final list = pages?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ??
        <Map<String, dynamic>>[];
    // Ordenadas como las devolvió el buscador.
    list.sort((a, b) => ((a['index'] as num?) ?? 99).compareTo((b['index'] as num?) ?? 99));
    return list;
  }

  /// Ítems del Internet Archive con ese ISBN (título, descripción, idioma).
  Future<List<Map<String, dynamic>>> archiveByIsbn(String isbn13) async {
    final data = await _getJson(Uri.https('archive.org', '/advancedsearch.php', {
      'q': 'isbn:$isbn13',
      'fl[]': 'identifier,title,description,language,creator,publisher,date',
      'rows': '5',
      'output': 'json',
    }));
    final docs = (data?['response'] as Map?)?['docs'] as List?;
    return docs?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ??
        const [];
  }

  static String archiveCoverUrl(String identifier) =>
      'https://archive.org/services/img/$identifier';
}
