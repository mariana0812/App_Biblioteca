// Prueba contra las fuentes reales (Google Books, Open Library, Internet
// Archive, Wikipedia). Solo corre con LIVE_LOOKUP=1 (workflow "Probar fuentes").
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_libros/data/repositories/book_lookup_repository.dart';
import 'package:gestor_libros/data/services/book_api_service.dart';
import 'package:gestor_libros/domain/models/book.dart';

void main() {
  final live = Platform.environment['LIVE_LOOKUP'] == '1';
  final repo = BookLookupRepository(api: BookApiService());

  void show(String label, Book? b) {
    // ignore: avoid_print
    print('--- $label\n título: ${b?.title}\n autores: ${b?.authors}\n páginas: ${b?.pageCount}'
        '\n portada: ${b?.coverUrl}\n descripción: ${b?.description?.substring(0, (b.description!.length).clamp(0, 300))}');
  }

  test('Wikipedia directa', () async {
    final pages = await BookApiService().wikipediaSearch('El espejismo de Dios Dawkins');
    // ignore: avoid_print
    print(pages.map((p) => '${p['title']} | ${p['description']}').join('\n'));
    expect(pages, isNotEmpty);
  }, skip: !live);

  for (final isbn in ['9789584260079', '9788497592208', '9789584295118']) {
    test('ISBN $isbn', () async {
      show(isbn, await repo.findByIsbn(isbn));
    }, skip: !live, timeout: const Timeout(Duration(minutes: 2)));
  }

  test('completar libro guardado como en la factura', () async {
    final saved = Book(
      id: 'x',
      title: 'El espejismo de Dios - 8. edición',
      isbn13: '9789584260079',
      publisher: 'Espasa Libros',
      addedAt: DateTime.now(),
    );
    final b = await repo.completeMissing(saved);
    show('completar', b);
    expect(b.description, isNotNull);
  }, skip: !live, timeout: const Timeout(Duration(minutes: 2)));
}
