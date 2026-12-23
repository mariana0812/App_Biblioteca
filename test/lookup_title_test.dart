import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_libros/data/repositories/book_lookup_repository.dart';

void main() {
  test('mainTitle quita edición, subtítulo y paréntesis', () {
    expect(BookLookupRepository.mainTitle('El espejismo de Dios - 8. edición'), 'El espejismo de Dios');
    expect(BookLookupRepository.mainTitle('Sapiens: De animales a dioses'), 'Sapiens');
    expect(BookLookupRepository.mainTitle('Cien años de soledad (edición conmemorativa)'),
        'Cien años de soledad');
    expect(BookLookupRepository.mainTitle('El extraño caso del Dr. Jekyll'), 'El extraño caso del Dr. Jekyll');
  });

  test('sameTitle compara sin tildes y evita libros distintos', () {
    expect(BookLookupRepository.sameTitle('El espejismo de Dios - 8. edición', 'El espejismo de Dios'), isTrue);
    expect(BookLookupRepository.sameTitle('Cien años de soledad', 'Cien anos de soledad (novela)'), isTrue);
    expect(BookLookupRepository.sameTitle('Maus', 'Maus'), isTrue);
    expect(BookLookupRepository.sameTitle('Maus', 'Mausoleo de Halicarnaso'), isFalse);
    expect(BookLookupRepository.sameTitle('El principito', 'Richard Dawkins'), isFalse);
  });

  test('tidyWikipedia quita la nota inicial y los asteriscos', () {
    final t = BookLookupRepository.tidyWikipedia(
        'Para el documental, véase The Root of All Evil?\n*El espejismo de Dios* es un ensayo de Richard Dawkins.');
    expect(t, 'El espejismo de Dios es un ensayo de Richard Dawkins.');
  });
}
