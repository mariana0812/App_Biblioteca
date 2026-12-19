import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_libros/domain/models/book.dart';
import 'package:gestor_libros/ui/core/widgets/status_widgets.dart';

void main() {
  testWidgets('la pastilla muestra el estado y el progreso', (tester) async {
    final book = Book(id: '1', title: 'Todo Mafalda', addedAt: DateTime(2026))
        .withStatus(ReadingStatus.reading, progress: 34);
    await tester.pumpWidget(
      MaterialApp(home: Center(child: StatusChip(book: book))),
    );
    expect(find.text('Leyendo · 34%'), findsOneWidget);
  });

  test('estado y progreso se guardan y se leen', () {
    final book = Book(id: '1', title: 'Maus', addedAt: DateTime(2026))
        .withStatus(ReadingStatus.read);
    final again = Book.fromJson(book.toJson());
    expect(again.status, ReadingStatus.read);
    expect(again.progress, 100);
    expect(again.finishedAt, isNotNull);
    expect(Book.fromJson({'id': '2', 'title': 'Viejo'}).status,
        ReadingStatus.pending);
  });
}
