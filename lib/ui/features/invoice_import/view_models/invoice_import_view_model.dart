import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../../../data/repositories/book_lookup_repository.dart';
import '../../../../data/services/book_api_service.dart';
import '../../../../data/services/invoice_pdf_service.dart';
import '../../../../domain/isbn.dart';
import '../../../../domain/models/book.dart';
import '../../../../domain/models/invoice.dart';
import '../../library/view_models/library_view_model.dart';

enum LookupStatus { pending, found, notFound }

class ImportItem {
  ImportItem(this.source, {this.owned}) : selected = owned == null;

  final InvoiceItem source;

  /// El libro ya está en la biblioteca (la lista de deseos no cuenta).
  final Book? owned;
  LookupStatus status = LookupStatus.pending;
  Book? metadata;
  bool selected;
}

class InvoiceImportViewModel extends ChangeNotifier {
  InvoiceImportViewModel({
    required this.library,
    required this.lookup,
    required this.invoices,
  });

  final LibraryViewModel library;
  final BookLookupRepository lookup;
  final InvoicePdfService invoices;

  String? fileName;
  ParsedInvoice? invoice;
  List<ImportItem> items = [];
  bool parsing = false;
  bool importing = false;
  String? error;
  String collection = Book.defaultCollection;

  bool _disposed = false;

  bool get enriching => items.any((i) => i.status == LookupStatus.pending);
  int get lookedUp => items.where((i) => i.status != LookupStatus.pending).length;
  int get selectedCount => items.where((i) => i.selected).length;

  /// Lo pagado por los libros marcados.
  double get selectedTotal => items
      .where((i) => i.selected)
      .fold(0.0, (sum, i) => sum + (i.source.unitPrice ?? 0) * i.source.quantity);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadFile(PlatformFile file) async {
    fileName = file.name;
    parsing = true;
    error = null;
    invoice = null;
    items = [];
    _notify();

    try {
      final parsed = invoices.parseBytes(await file.readAsBytes());
      invoice = parsed;
      items = [
        for (final it in parsed.items)
          ImportItem(it, owned: library.ownedByIsbn(it.isbn13)),
      ];
      if (items.isEmpty) {
        error = 'No encontré códigos ISBN en este PDF. Si la factura no los '
            'trae, agrega los libros por título.';
      }
    } catch (e) {
      error = 'No pude leer el PDF ($e).';
    }
    parsing = false;
    _notify();
    await _enrich();
  }

  /// Busca los datos de cada libro en línea, de a 3 a la vez.
  Future<void> _enrich() async {
    const batchSize = 3;
    final pending = List.of(items);
    for (var i = 0; i < pending.length; i += batchSize) {
      if (_disposed) return;
      final batch = pending.skip(i).take(batchSize);
      await Future.wait(batch.map((it) async {
        Book? found;
        try {
          found = await lookup.findByIsbn(it.source.isbn13);
        } catch (_) {}
        it.metadata = found;
        it.status = found == null ? LookupStatus.notFound : LookupStatus.found;
      }));
      _notify();
    }
  }

  void toggle(ImportItem item, bool value) {
    item.selected = value;
    _notify();
  }

  void setCollection(String value) {
    collection = value.trim().isEmpty ? Book.defaultCollection : value.trim();
  }

  /// El libro tal como quedará guardado.
  Book draftFor(ImportItem item) {
    final src = item.source;
    final meta = item.metadata;
    final base = meta ??
        Book(
          id: '',
          title: src.guessedTitle,
          authors: src.guessedAuthor == null ? const [] : [src.guessedAuthor!],
          isbn13: src.isbn13,
          isbn10: Isbn.to10(src.isbn13),
          coverUrl: BookApiService.openLibraryCoverUrl(src.isbn13),
          addedAt: DateTime.now(),
        );
    return base.copyWith(
      isbn13: src.isbn13,
      authors: base.authors.isEmpty && src.guessedAuthor != null
          ? [src.guessedAuthor!]
          : null,
      collection: collection,
      copies: src.quantity,
      purchase: Purchase(
        store: invoice?.store,
        invoiceNumber: invoice?.number,
        date: invoice?.date,
        price: src.unitPrice,
      ),
    );
  }

  /// Agrega los seleccionados. Los que ya tenías suman copias y los que
  /// estaban en la lista de deseos pasan a la biblioteca.
  Future<int> importSelected() async {
    importing = true;
    _notify();
    var count = 0;
    final drafts = <Book>[];
    for (final it in items.where((i) => i.selected)) {
      final owned = it.owned;
      if (owned != null) {
        await library.addCopies(library.byId(owned.id) ?? owned, it.source.quantity);
        count++;
        continue;
      }
      final draft = draftFor(it);
      if (library.wishFor(draft) != null) {
        await library.addBought(draft);
        count++;
      } else {
        drafts.add(draft);
      }
    }
    await library.addAll(drafts);
    count += drafts.length;
    importing = false;
    _notify();
    return count;
  }
}
