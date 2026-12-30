import '../models/book.dart';
import '../text_utils.dart';

/// Busca en la lista de deseos el libro que se acaba de comprar: primero por
/// ISBN y, si es otra edición, por el mismo título y autor.
Book? findWish(Iterable<Book> books, Book bought) {
  final wishes = books.where((b) => !b.owned && b.id != bought.id).toList();
  for (final w in wishes) {
    if (w.isbn13 != null && w.isbn13 == bought.isbn13) return w;
  }
  final title = _titleKey(bought.title);
  if (title.isEmpty) return null;
  for (final w in wishes) {
    if (_titleKey(w.title) == title && _sameAuthor(w, bought)) return w;
  }
  return null;
}

/// El libro deseado, ya comprado: queda con los datos de la compra y conserva
/// lo que le habías puesto (notas, etiquetas, colección…).
Book fulfillWish(Book wish, Book bought) => bought.copyWith(
      id: wish.id,
      addedAt: DateTime.now(),
      authors: bought.authors.isEmpty ? wish.authors : null,
      publisher: bought.publisher ?? wish.publisher,
      publishedDate: bought.publishedDate ?? wish.publishedDate,
      pageCount: bought.pageCount ?? wish.pageCount,
      description: bought.description ?? wish.description,
      coverUrl: bought.coverUrl ?? wish.coverUrl,
      language: bought.language ?? wish.language,
      collection:
          bought.collection == Book.defaultCollection ? wish.collection : bought.collection,
      tags: {...wish.tags, ...bought.tags}.toList(),
      bookmarked: wish.bookmarked || bought.bookmarked,
      notes: bought.notes ?? wish.notes,
    );

/// Título sin tildes, signos ni "8. edición". Conserva subtítulos y tomos,
/// para no confundir "Dune" con "Dune: el mesías".
String _titleKey(String title) => foldForSearch(title)
    .replaceAll(RegExp(r'\s*[-–—(\[][^-–—(\[]*\bedicion\b.*$'), '')
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

/// Algún autor en común: "G. García Márquez" y "García Márquez, Gabriel".
bool _sameAuthor(Book a, Book b) {
  Set<String> words(String name) => foldForSearch(name)
      .split(RegExp(r'[^\p{L}]+', unicode: true))
      .where((w) => w.length > 2)
      .toSet();
  for (final x in a.authors.map(words)) {
    for (final y in b.authors.map(words)) {
      if (x.isEmpty || y.isEmpty) continue;
      if (x.containsAll(y) || y.containsAll(x)) return true;
    }
  }
  return false;
}
