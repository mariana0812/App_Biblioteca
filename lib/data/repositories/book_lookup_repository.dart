import 'package:flutter/foundation.dart';

import '../../domain/isbn.dart';
import '../../domain/models/book.dart';
import '../../domain/text_utils.dart';
import '../services/book_api_service.dart';

/// Busca datos de libros en línea y los devuelve como borradores de [Book].
/// Fuentes, en orden: Google Books, Open Library y, para la descripción,
/// otras ediciones en Google Books, el Internet Archive y Wikipedia.
class BookLookupRepository {
  BookLookupRepository({required BookApiService api}) : _api = api;

  final BookApiService _api;

  /// Busca en varias fuentes y combina lo que encuentre: lo que falte en
  /// una se completa con la siguiente.
  Future<Book?> findByIsbn(String isbn13) async {
    final found = <Book>[];

    // 1. Google Books por ISBN, y la ficha completa del primer resultado.
    try {
      final items = await _api.googleBooks('isbn:$isbn13', max: 5);
      for (var i = 0; i < items.length; i++) {
        var book = _fromGoogle(items[i]);
        final id = items[i]['id'] as String?;
        if (i == 0 && id != null && (book.description == null || book.pageCount == null)) {
          final full = await _api.googleVolume(id);
          if (full != null) book = _fill(book, _fromGoogle(full));
        }
        found.add(book);
      }
    } catch (e) {
      debugPrint('Google Books falló para $isbn13: $e');
    }

    // 2. Open Library: datos de la edición, y la descripción de la obra.
    try {
      final data = await _api.openLibraryByIsbn(isbn13);
      if (data != null) found.add(_fromOpenLibraryData(data));
    } catch (e) {
      debugPrint('Open Library falló para $isbn13: $e');
    }
    try {
      final extra = await _openLibraryEditionAndWork(isbn13);
      if (extra != null) found.add(extra);
    } catch (e) {
      debugPrint('Open Library (obra) falló para $isbn13: $e');
    }

    if (found.isEmpty) return null;
    var book = found.first;
    for (final other in found.skip(1)) {
      book = _fill(book, other);
    }

    // 3. Sin descripción: otras ediciones, Internet Archive y Wikipedia.
    book = await _fillDescription(book, isbn13: isbn13);

    return book.copyWith(
      isbn13: isbn13,
      isbn10: book.isbn10 ?? Isbn.to10(isbn13),
      coverUrl: book.coverUrl ?? BookApiService.openLibraryCoverUrl(isbn13),
    );
  }

  /// Completa lo que le falte a un libro que ya está guardado, sin cambiar
  /// lo que ya tiene (ni lo que escribiste a mano).
  Future<Book> completeMissing(Book book) async {
    Book? found;
    final isbn = book.isbn13;
    if (isbn != null) {
      found = await findByIsbn(isbn);
    } else if (book.title.isNotEmpty) {
      final q = [book.title, if (book.authors.isNotEmpty) book.authors.first].join(' ');
      final results = await searchByTitle(q);
      if (results.isNotEmpty) found = results.first;
    }
    var result = book;
    if (found != null) {
      result = book.copyWith(
        authors: book.authors.isEmpty ? found.authors : null,
        publisher: book.publisher ?? found.publisher,
        publishedDate: book.publishedDate ?? found.publishedDate,
        pageCount: book.pageCount ?? found.pageCount,
        description: book.description ?? found.description,
        isbn10: book.isbn10 ?? found.isbn10,
        coverUrl: _hasRealCover(book) ? null : found.coverUrl,
      );
    }
    // Si sigue sin descripción, prueba con el título y autor que tú guardaste
    // (a veces son mejores que los que trae la búsqueda por ISBN).
    final sameAsFound = found != null &&
        foldForSearch(mainTitle(found.title)) == foldForSearch(mainTitle(book.title));
    if (result.description == null && !sameAsFound) {
      result = await _fillDescription(result, isbn13: isbn);
    }
    return result;
  }

  /// La portada genérica de Open Library por ISBN casi nunca existe.
  static bool _hasRealCover(Book b) =>
      b.coverUrl != null && !b.coverUrl!.contains('covers.openlibrary.org/b/isbn/');

  /// Prueba varias fuentes hasta encontrar una descripción. Si de paso
  /// encuentra una portada y el libro no tiene, también la pone.
  Future<Book> _fillDescription(Book book, {String? isbn13}) async {
    if (book.description != null || book.title.isEmpty) return book;
    final steps = <(String, Future<Book?> Function(Book))>[
      ('otras ediciones', _fromOtherEditions),
      if (isbn13 != null) ('Internet Archive', (b) => _fromArchive(b, isbn13)),
      ('Wikipedia', _fromWikipedia),
    ];
    var current = book;
    for (final (name, step) in steps) {
      try {
        final extra = await step(current);
        if (extra == null) continue;
        current = current.copyWith(
          authors: current.authors.isEmpty && extra.authors.isNotEmpty ? extra.authors : null,
          description: current.description ?? extra.description,
          coverUrl: _hasRealCover(current) ? null : extra.coverUrl,
        );
        if (current.description != null) break;
      } catch (e) {
        debugPrint('$name falló: $e');
      }
    }
    return current;
  }

  /// "El espejismo de Dios - 8. edición" -> "El espejismo de Dios"
  static String mainTitle(String title) => title
      .split(RegExp(r'\s[-–—]\s|:|\(|\['))
      .first
      .trim();

  static String _lastName(String author) {
    final a = author.contains(',') ? author.split(',').first : author.split(' ').last;
    return foldForSearch(a.trim());
  }

  /// ¿El título encontrado es el mismo libro? (sin tildes ni mayúsculas)
  static bool sameTitle(String wanted, String found) {
    final w = foldForSearch(mainTitle(wanted));
    final f = foldForSearch(found.replaceAll(RegExp(r'\s*\(.*?\)'), '').trim());
    if (w.length < 3 || f.length < 3) return false;
    return w == f || (f.contains(w) && w.length >= 6) || (w.contains(f) && f.length >= 6);
  }

  Future<Book?> _fromOtherEditions(Book book) async {
    final title = mainTitle(book.title);
    final queries = [
      if (book.authors.isNotEmpty) 'intitle:"$title" inauthor:"${book.authors.first}"',
      'intitle:"$title"',
    ];
    for (final q in queries) {
      final items = await _api.googleBooks(q, max: 15);
      for (final item in items) {
        final b = _fromGoogle(item);
        final lang = b.language;
        final authorOk = book.authors.isEmpty ||
            b.authors.any((a) => _lastName(a) == _lastName(book.authors.first));
        if (b.description != null &&
            sameTitle(title, b.title) &&
            authorOk &&
            (lang == null || lang == 'es' || lang == book.language)) {
          return Book(id: '', title: b.title, description: b.description, addedAt: DateTime.now());
        }
      }
    }
    return null;
  }

  Future<Book?> _fromArchive(Book book, String isbn13) async {
    final docs = await _api.archiveByIsbn(isbn13);
    for (final d in docs) {
      String? text(Object? v) => v is List ? v.map((e) => e.toString()).join('\n') : v?.toString();
      final lang = foldForSearch(text(d['language']) ?? '');
      final spanish = lang.isEmpty || lang.contains('spa') || lang.contains('es');
      var desc = cleanText(text(d['description']));
      if (desc != null && (desc.length < 60 || !spanish)) desc = null;
      final id = d['identifier'] as String?;
      return Book(
        id: '',
        title: text(d['title']) ?? '',
        description: desc,
        coverUrl: id == null ? null : BookApiService.archiveCoverUrl(id),
        addedAt: DateTime.now(),
      );
    }
    return null;
  }

  static const _bookWords = [
    'libro', 'novela', 'ensayo', 'obra', 'cuento', 'relato', 'poemario', 'poesia',
    'historieta', 'manga', 'saga', 'escrito por', 'publicado',
  ];

  Future<Book?> _fromWikipedia(Book book) async {
    final title = mainTitle(book.title);
    final author = book.authors.isEmpty ? '' : book.authors.first;
    final pages = await _api.wikipediaSearch(author.isEmpty ? '$title libro' : '$title $author');
    for (final p in pages) {
      final pageTitle = p['title'] as String? ?? '';
      if (!sameTitle(title, pageTitle)) continue;
      final extract = tidyWikipedia(p['extract'] as String?);
      if (extract == null || extract.length < 60) continue;
      final shortDesc = (p['description'] as String?)?.trim() ?? '';
      final about = foldForSearch('$shortDesc $extract');
      final firstSentence = foldForSearch(extract.split('. ').first);
      final isBook = _bookWords.any(foldForSearch(shortDesc.isEmpty ? firstSentence : shortDesc).contains);
      final ok = author.isNotEmpty ? about.contains(_lastName(author)) : isBook;
      if (!ok) continue;
      // "libro de Richard Dawkins" -> autor, si el libro no tenía.
      final m = RegExp(r'^(?:libro|novela|ensayo|obra|cuento|poemario|historieta)\s+(?:\w+\s+)?de\s+(.+)$',
              caseSensitive: false)
          .firstMatch(shortDesc);
      final image = (p['original'] as Map?)?['source'] as String?;
      return Book(
        id: '',
        title: pageTitle,
        authors: author.isEmpty && m != null ? [m.group(1)!.trim()] : const [],
        description: '$extract\n\n(Fuente: Wikipedia)',
        coverUrl: image,
        addedAt: DateTime.now(),
      );
    }
    return null;
  }

  /// Quita de la introducción de Wikipedia las notas del principio
  /// ("Para el documental, véase…") y los asteriscos de énfasis.
  static String? tidyWikipedia(String? text) {
    final t = cleanText(text);
    if (t == null) return null;
    final lines = t.split('\n').map((l) => l.trim()).toList();
    while (lines.isNotEmpty) {
      final l = foldForSearch(lines.first);
      final hatnote = lines.first.isEmpty ||
          (lines.first.length < 160 &&
              (l.contains('vease') || l.startsWith('para otros usos') || l.startsWith('no debe confundirse')));
      if (!hatnote) break;
      lines.removeAt(0);
    }
    final out = lines
        .join('\n')
        .replaceAllMapped(RegExp(r'\*{1,2}([^*\n]+)\*{1,2}'), (m) => m.group(1)!)
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    return out.isEmpty ? null : out;
  }


  /// Llena los campos vacíos de [a] con los de [b].
  Book _fill(Book a, Book b) => a.copyWith(
        title: a.title.isEmpty ? b.title : null,
        authors: a.authors.isEmpty && b.authors.isNotEmpty ? b.authors : null,
        isbn13: a.isbn13 ?? b.isbn13,
        isbn10: a.isbn10 ?? b.isbn10,
        publisher: a.publisher ?? b.publisher,
        publishedDate: a.publishedDate ?? b.publishedDate,
        pageCount: a.pageCount ?? b.pageCount,
        description: a.description ?? b.description,
        coverUrl: a.coverUrl ?? b.coverUrl,
        language: a.language ?? b.language,
      );

  Future<Book?> _openLibraryEditionAndWork(String isbn13) async {
    final ed = await _api.openLibraryEdition(isbn13);
    if (ed == null) return null;
    String? description = _olText(ed['description']);
    var authors = <String>[];
    final works = ed['works'] as List?;
    if (works != null && works.isNotEmpty) {
      final key = (works.first as Map)['key'] as String?;
      if (key != null) {
        final work = await _api.openLibraryKey(key);
        description ??= _olText(work?['description']);
        for (final a in (work?['authors'] as List?) ?? const []) {
          final authorKey = ((a as Map)['author'] as Map?)?['key'] as String?;
          if (authorKey == null || authors.length >= 3) continue;
          final author = await _api.openLibraryKey(authorKey);
          final name = author?['name'] as String?;
          if (name != null) authors.add(name);
        }
      }
    }
    final covers = ed['covers'] as List?;
    final coverId = covers == null || covers.isEmpty ? null : covers.first;
    final publishers = (ed['publishers'] as List?) ?? const [];
    return Book(
      id: '',
      title: cleanText(ed['title'] as String?) ?? '',
      authors: authors,
      publisher: publishers.isEmpty ? null : publishers.first.toString(),
      publishedDate: ed['publish_date'] as String?,
      pageCount: (ed['number_of_pages'] as num?)?.toInt(),
      description: cleanText(description),
      coverUrl: coverId is num && coverId > 0
          ? 'https://covers.openlibrary.org/b/id/$coverId-L.jpg'
          : null,
      addedAt: DateTime.now(),
    );
  }

  /// Open Library guarda la descripción como texto o como {"value": "…"}.
  static String? _olText(Object? v) =>
      v is String ? v : (v is Map ? v['value'] as String? : null);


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
