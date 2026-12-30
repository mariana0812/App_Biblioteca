import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../domain/models/book.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/status_widgets.dart';
import '../../book_edit/views/book_edit_screen.dart';
import 'book_tiles.dart';

/// Ejecuta Editar / Sumar copia / Eliminar. Devuelve true si el libro se
/// eliminó (para que la pantalla de detalle se cierre).
Future<bool> handleBookAction(
  BuildContext context,
  Book book,
  BookAction action,
) async {
  final library = AppScope.of(context).library;
  final messenger = ScaffoldMessenger.of(context);

  switch (action) {
    case BookAction.edit:
      await Navigator.of(context).push(
        MaterialPageRoute<bool>(builder: (_) => BookEditScreen(book: book)),
      );
      return false;
    case BookAction.status:
      final updated = await pickStatus(context, book);
      if (updated != null) await library.update(updated);
      return false;
    case BookAction.addCopy:
      await library.addCopy(book);
      messenger.showSnackBar(
        SnackBar(
          content: Text(book.owned
              ? 'Ahora tienes ${book.copies + 1} copias'
              : '«${book.title}» pasó de tu lista de deseos a tu biblioteca'),
        ),
      );
      return false;
    case BookAction.delete:
      final ok = await confirmDialog(
        context,
        title: 'Eliminar libro',
        message: '¿Quitar «${book.title}» de tu biblioteca?',
        confirmLabel: 'Eliminar',
      );
      if (!ok) return false;
      await library.delete(book.id);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Eliminaste «${book.title}»'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () => library.addAll([book]),
          ),
        ),
      );
      return true;
  }
}
