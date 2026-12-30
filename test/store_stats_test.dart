import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_libros/domain/models/book.dart';
import 'package:gestor_libros/domain/use_cases/store_stats.dart';

void main() {
  var n = 0;
  Book book(String? store,
          {double? price, int copies = 1, ReadingStatus status = ReadingStatus.pending}) =>
      Book(
        id: '${n++}',
        title: 'Libro $n',
        addedAt: DateTime.utc(2026, 12, 1),
        copies: copies,
        status: status,
        purchase: store == null && price == null ? null : Purchase(store: store, price: price),
      );

  test('cuenta los libros de cada tienda y ordena de mayor a menor', () {
    final stats = storeStats([
      book('Panamericana'),
      book('Buscalibre', price: 50000),
      book('Buscalibre', price: 30000, copies: 2),
    ]);
    expect(stats.map((s) => '${s.name}: ${s.booksLabel}'),
        ['Buscalibre: 2 libros', 'Panamericana: 1 libro']);
    expect(stats.first.spent, 110000);
  });

  test('junta la misma tienda escrita distinto', () {
    final stats = storeStats([book('Buscalibre'), book(' BUSCALIBRE '), book('Buscalibre')]);
    expect(stats, hasLength(1));
    expect(stats.single.name, 'Buscalibre');
    expect(stats.single.books, 3);
  });

  test('sin tienda va al final y la lista de deseos no se cuenta', () {
    final stats = storeStats([
      book(null),
      book(null),
      book('Nacional'),
      book('Nacional', status: ReadingStatus.wishlist),
    ]);
    expect(stats.map((s) => s.name), ['Nacional', noStoreLabel]);
    expect(stats.map((s) => s.books), [1, 2]);
  });

  test('biblioteca vacía', () => expect(storeStats(const []), isEmpty));
}
