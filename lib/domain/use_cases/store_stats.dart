import '../models/book.dart';
import '../text_utils.dart';

/// Cuántos libros tienes de una tienda y cuánto has pagado en ella.
class StoreStat {
  const StoreStat({required this.name, required this.books, required this.spent});

  final String name;

  /// Títulos que tienes (no cuenta la lista de deseos).
  final int books;

  /// Lo pagado, contando todos los ejemplares con precio.
  final double spent;

  String get booksLabel => books == 1 ? '1 libro' : '$books libros';
}

const noStoreLabel = 'Sin tienda';

/// Agrupa los libros por tienda, de la que más tiene a la que menos.
/// "Buscalibre", "buscalibre " y "BUSCALIBRE" cuentan como la misma, con el
/// nombre que más se repite. Los libros sin tienda van al final.
List<StoreStat> storeStats(Iterable<Book> books) {
  final names = <String, Map<String, int>>{};
  final counts = <String, int>{};
  final spent = <String, double>{};

  for (final b in books) {
    final name = (b.purchase?.store ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    final key = foldForSearch(name);
    final spellings = names.putIfAbsent(key, () => {});
    spellings[name] = (spellings[name] ?? 0) + 1;
    counts[key] = (counts[key] ?? 0) + (b.owned ? 1 : 0);
    spent[key] = (spent[key] ?? 0) + (b.purchase?.price ?? 0) * b.copies;
  }

  String display(String key) => key.isEmpty
      ? noStoreLabel
      : names[key]!.entries.reduce((a, b) => b.value > a.value ? b : a).key;

  final keys = names.keys.toList()
    ..sort((a, b) {
      if (a.isEmpty != b.isEmpty) return a.isEmpty ? 1 : -1;
      final byCount = counts[b]!.compareTo(counts[a]!);
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  return [
    for (final k in keys) StoreStat(name: display(k), books: counts[k]!, spent: spent[k]!),
  ];
}
