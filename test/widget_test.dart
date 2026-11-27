import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_libros/domain/models/book.dart';
import 'package:gestor_libros/ui/core/widgets/book_cover.dart';

void main() {
  testWidgets('sin portada muestra el título', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: BookCover(
            book: Book(id: '1', title: 'El proceso', addedAt: DateTime(2026)),
            width: 120,
            height: 180,
          ),
        ),
      ),
    );
    expect(find.text('El proceso'), findsOneWidget);
  });
}
