import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_libros/domain/isbn.dart';
import 'package:gestor_libros/domain/use_cases/invoice_parser.dart';

// Renglones con el mismo formato de una factura de Buscalibre
// (sin los datos personales del comprador).
const _lines = [
  'Factura Electrónica de Venta: FVL-3155876',
  'Fecha de Expedición: 19/11/2026 00:00',
  'BUSCALIBRE COLOMBIA S.A.S.',
  '1 9789585382824 TAVITO EL ÁGUILA DORADA - GUSTAVO HENAO 1,00 94 18.600,00 2.820,75 0,00 15.779,25 0,00',
  '5 9789585982673 MAUS - ART SPIEGELMAN - PENGUIN RANDOM HOUSE 1,00 94 62.300,13 9.448,00 0,00 52.852,13 0,00',
  'GRUPO EDITORIAL ARGENTINA',
  '6 9788433978158 SIETE BREVES LECCIONES DE FISICA - CARLO ROVELLI 1,00 94 36.400,07 5.520,18 0,00 30.879,89 0,00',
  '9 9786287572676 ¿DÓNDE ESTÁ GROGU? 1,00 94 13.300,00 2.016,99 0,00 11.283,01 0,00',
];

void main() {
  test('lee encabezado y libros de una factura tipo Buscalibre', () {
    final inv = const InvoiceParser().parseLines(_lines);

    expect(inv.number, 'FVL-3155876');
    expect(inv.store, 'Buscalibre');
    expect(inv.date, DateTime(2026, 11, 19));
    expect(inv.items.map((i) => i.isbn13), [
      '9789585382824',
      '9789585982673',
      '9788433978158',
      '9786287572676',
    ]);

    final rovelli = inv.items[2];
    expect(rovelli.guessedTitle, 'Siete breves lecciones de fisica');
    expect(rovelli.guessedAuthor, 'Carlo Rovelli');
    expect(rovelli.quantity, 1);
    expect(rovelli.unitPrice, closeTo(30879.89, 0.001));
  });

  test('ISBN: validación y conversión', () {
    expect(Isbn.isValid13('9788494274732'), isTrue);
    expect(Isbn.to10('9788494274732'), '8494274732');
    expect(Isbn.normalize('84-942-7473-2'), '9788494274732');
    expect(Isbn.normalize('978-84-942-7473-3'), isNull);
  });
}
