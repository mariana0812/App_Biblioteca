import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_libros/domain/models/book.dart';

void main() {
  final base = Book(id: '1', title: 'Maus', addedAt: DateTime.utc(2026, 12, 1));

  test('la calificación se guarda y se lee en el JSON', () {
    final rated = base.withRating(4);
    expect(Book.fromJson(rated.toJson()).rating, 4);
    expect(base.toJson().containsKey('rating'), isFalse);
  });

  test('withRating limita a 1–5 y permite quitarla', () {
    expect(base.withRating(9).rating, 5);
    expect(base.withRating(4).withRating(null).rating, isNull);
  });

  test('cambiar el estado no borra la calificación', () {
    final b = base.withRating(5).withStatus(ReadingStatus.read);
    expect(b.rating, 5);
    expect(b.copyWith(title: 'Maus I').rating, 5);
  });
}
