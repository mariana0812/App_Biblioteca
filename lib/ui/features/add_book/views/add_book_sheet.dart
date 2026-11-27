import 'package:flutter/material.dart';

import '../../../../domain/models/book.dart';
import '../../../core/platform.dart';
import '../../book_edit/views/book_edit_screen.dart';
import '../../invoice_import/views/invoice_import_screen.dart';
import 'isbn_screen.dart';
import 'search_title_screen.dart';

/// Hoja con las cuatro formas de agregar libros.
Future<void> showAddBookSheet(BuildContext context) {
  void go(BuildContext sheetContext, Widget screen) {
    Navigator.pop(sheetContext);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Agregar libros',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.search),
            title: const Text('Buscar por título o autor'),
            subtitle: const Text('Busca en Google Books y Open Library'),
            onTap: () => go(sheetContext, const SearchTitleScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.qr_code_scanner),
            title: const Text('ISBN o código de barras'),
            subtitle: Text(
              isMobile
                  ? 'Escanéalo con la cámara o escríbelo'
                  : 'Escríbelo o usa un lector de código de barras USB',
            ),
            onTap: () => go(sheetContext, const IsbnScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long),
            title: const Text('Importar factura (PDF)'),
            subtitle: const Text('Agrega todos los libros de una compra'),
            onTap: () => go(sheetContext, const InvoiceImportScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: const Text('Agregar a mano'),
            onTap: () => go(
              sheetContext,
              BookEditScreen(book: Book.blank(), isNew: true),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
