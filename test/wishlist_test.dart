import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_libros/domain/models/book.dart';
import 'package:gestor_libros/domain/use_cases/wishlist.dart';

void main() {
  Book book(String id, String title,
          {String? isbn,
          List<String> authors = const [],
          ReadingStatus status = ReadingStatus.wishlist}) =>
      Book(
        id: id,
        title: title,
        isbn13: isbn,
        authors: authors,
        status: status,
        addedAt: DateTime.utc(2026, 12, 1),
      );
  Book bought(String title, {String? isbn, List<String> authors = const []}) =>
      book('', title, isbn: isbn, authors: authors, status: ReadingStatus.pending);

  test('encuentra el deseo por ISBN', () {
    final wish = book('w', 'Otro título', isbn: '9789584260079');
    expect(findWish([wish], bought('El espejismo de Dios', isbn: '9789584260079'))?.id, 'w');
  });

  test('encuentra el deseo de otra edición por título y autor', () {
    final wish = book('w', 'El espejismo de Dios', isbn: '1', authors: ['Dawkins, Richard']);
    final b = bought('El Espejismo de Dios - 8. edición', isbn: '2', authors: ['Richard Dawkins']);
    expect(findWish([wish], b)?.id, 'w');
  });

  test('no confunde libros parecidos', () {
    const frank = ['Frank Herbert'];
    final wishes = [book('1', 'Dune: El mesías de Dune', authors: frank)];
    expect(findWish(wishes, bought('Dune', authors: frank)), isNull);
    expect(findWish([book('1', 'Maus I', authors: ['Spiegelman'])],
        bought('Maus II', authors: ['Spiegelman'])), isNull);
    expect(findWish([book('1', 'Poemas', authors: ['Ana Ruiz'])],
        bought('Poemas', authors: ['Luis Gil'])), isNull);
    expect(findWish([book('1', 'Poemas')], bought('Poemas')), isNull);
  });

  test('ignora los libros que ya tienes', () {
    final owned = book('o', 'Maus', isbn: '1', status: ReadingStatus.read);
    expect(findWish([owned], bought('Maus', isbn: '1')), isNull);
  });

  test('al comprarlo sale de deseos y conserva tus notas', () {
    final wish = book('w', 'Maus').copyWith(notes: 'Me lo recomendaron', tags: ['cómic']);
    final done = fulfillWish(
      wish,
      bought('Maus').copyWith(purchase: const Purchase(store: 'Buscalibre', price: 90000)),
    );
    expect(done.id, 'w');
    expect(done.owned, isTrue);
    expect(done.copies, 1);
    expect(done.purchase?.store, 'Buscalibre');
    expect(done.notes, 'Me lo recomendaron');
    expect(done.tags, ['cómic']);
  });
}
