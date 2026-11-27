import 'package:flutter/material.dart';

import 'app.dart';
import 'data/repositories/book_lookup_repository.dart';
import 'data/repositories/library_repository.dart';
import 'data/services/book_api_service.dart';
import 'data/services/invoice_pdf_service.dart';
import 'data/services/local_storage_service.dart';
import 'ui/features/library/view_models/library_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final library = LibraryViewModel(
    repository: LibraryRepository(storage: LocalStorageService()),
  );
  final lookup = BookLookupRepository(api: BookApiService());
  final invoices = InvoicePdfService();

  runApp(GestorLibrosApp(library: library, lookup: lookup, invoices: invoices));
  await library.load();
}
