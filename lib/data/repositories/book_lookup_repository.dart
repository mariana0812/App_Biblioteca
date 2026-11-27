import 'package:flutter/foundation.dart';

import '../../domain/isbn.dart';
import '../../domain/models/book.dart';
import '../../domain/text_utils.dart';
import '../services/book_api_service.dart';

/// Busca datos de libros en línea (Google Books primero, Open Library para
/// completar lo que falte) y los devuelve como borradores de [Book].
class BookLookupRepository {
  BookLookupRepository({required BookApiService api}) : _api = api;

  final BookApiService _api;

  Future<Book?> findByIsbn(String isbn13) async {
    Book? google;
    Book? openLibrary;
    try {
      final items = await _api.googleBooks('isbn:$isbn13', max: 3);
      if (items.isNotEmpty) google = _fromGoogle(items.first);
    } catch (e) {
      debugPrint('Google Books falló para $isbn13: $e');
    }
    try {
      final data = await _api.openLibraryByIsbn(isbn13);
      if (data != null) openLibrary = _fromOpenLibraryData(data);
    } catch (e) {
      debugPrint('Open Library falló para $isbn13: $e');
    }
    if (google == null && openLibrary == null) return null;

    final base = google ?? openLibrary!;
    final other = google == null ? null : openLibrary;
    return base.copyWith(
      isbn13: isbn13,
      isbn10: base.isbn10 ?? other?.isbn10 ?? Isbn.to10(isbn13),
      authors: base.authors.isNotEmpty ? base.authors : other?.authors,
      publisher: base.publisher ?? other?.publisher,
      publishedDate: base.publishedDate ?? other?.publishedDate,
      pageCount: base.pageCount ?? other?.pageCount,
      description: base.description ?? other?.description,
      coverUrl: base.coverUrl ??
          other?.coverUrl ??
          BookApiService.openLibraryCoverUrl(isbn13),
    );
  }

  Future<List<Book>> searchByTitle(String query) async {
    List<Book> results = const [];
    try {
      results = (await _api.googleBooks(query))
          .map(_fromGoogle)
          .where((b) => b.title.isNotEmpty)
          .toList();
    } catch (e) {
      debugPrint('Google Books falló: $e');
    }
    if (results.isNotEmpty) return results;
    final docs = await _api.openLibrarySearch(query);
    return docs.map(_fromOpenLibrarySearch).where((b) => b.title.isNotEmpty).toList();
  }

  Book _fromGoogle(Map<String, dynamic> item) {
    final info = Map<String, dynamic>.from((item['volumeInfo'] as Map?) ?? const {});
    String? isbn13;
    String? isbn10;
    for (final raw in (info['industryIdentifiers'] as List?) ?? const []) {
      final id = Map<String, dynamic>.from(raw as Map);
      if (id['type'] == 'ISBN_13') isbn13 = id['identifier'] as String?;
      if (id['type'] == 'ISBN_10') isbn10 = id['identifier'] as String?;
    }
    final links = info['imageLinks'] as Map?;
    var cover = (links?['thumbnail'] ?? links?['smallThumbnail']) as String?;
    cover = cover?.replaceFirst('http://', 'https://').replaceAll('&edge=curl', '');
    final title = [info['title'], info['subtitle']]
        .whereType<String>()
        .where((s) => s.trim().isNotEmpty)
        .join(': ');

    return Book(
      id: '',
      title: cleanText(title) ?? '',
      authors: ((info['authors'] as List?) ?? const [])
          .map((e) => cleanText(e.toString()) ?? '')
          .where((s) => s.isNotEmpty)
          .toList(),
      isbn13: isbn13,
      isbn10: isbn10,
      publisher: cleanText(info['publisher'] as String?),
      publishedDate: info['publishedDate'] as String?,
      pageCount: (info['pageCount'] as num?)?.toInt(),
      description: cleanText(info['description'] as String?),
      coverUrl: cover ??
          (isbn13 == null ? null : BookApiService.openLibraryCoverUrl(isbn13)),
      language: info['language'] as String?,
      addedAt: DateTime.now(),
    );
  }

  Book _fromOpenLibraryData(Map<String, dynamic> d) {
    List<String> names(Object? list) => ((list as List?) ?? const [])
        .map((e) => (e is Map ? e['name'] : e)?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
    final ids = (d['identifiers'] as Map?) ?? const {};
    final cover = d['cover'] as Map?;
    final title = [d['title'], d['subtitle']]
        .whereType<String>()
        .where((s) => s.trim().isNotEmpty)
        .join(': ');
    final publishers = names(d['publishers']);

    return Book(
      id: '',
      title: cleanText(title) ?? '',
      authors: names(d['authors']),
      isbn13: (ids['isbn_13'] as List?)?.firstOrNull?.toString(),
      isbn10: (ids['isbn_10'] as List?)?.firstOrNull?.toString(),
      publisher: publishers.isEmpty ? null : publishers.first,
      publishedDate: d['publish_date'] as String?,
      pageCount: (d['number_of_pages'] as num?)?.toInt(),
      coverUrl: (cover?['large'] ?? cover?['medium']) as String?,
      addedAt: DateTime.now(),
    );
  }

  Book _fromOpenLibrarySearch(Map<String, dynamic> d) {
    String? isbn13;
    for (final raw in (d['isbn'] as List?) ?? const []) {
      final n = Isbn.normalize(raw.toString());
      if (n != null) {
        isbn13 = n;
        break;
      }
    }
    final coverId = d['cover_i'];
    final publishers = (d['publisher'] as List?) ?? const [];
    return Book(
      id: '',
      title: cleanText(d['title'] as String?) ?? '',
      authors: ((d['author_name'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      isbn13: isbn13,
      isbn10: isbn13 == null ? null : Isbn.to10(isbn13),
      publisher: publishers.isEmpty ? null : publishers.first.toString(),
      publishedDate: d['first_publish_year']?.toString(),
      pageCount: (d['number_of_pages_median'] as num?)?.toInt(),
      coverUrl: coverId == null
          ? null
          : 'https://covers.openlibrary.org/b/id/$coverId-L.jpg',
      addedAt: DateTime.now(),
    );
  }
}
