import 'package:flutter/material.dart';

import 'app.dart';
import 'config.dart';
import 'data/repositories/book_lookup_repository.dart';
import 'data/repositories/library_repository.dart';
import 'data/services/book_api_service.dart';
import 'data/services/cloud_service.dart';
import 'data/services/invoice_pdf_service.dart';
import 'data/services/local_storage_service.dart';
import 'ui/features/account/view_models/account_view_model.dart';
import 'ui/features/library/view_models/library_view_model.dart';
import 'ui/features/settings/view_models/appearance_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final repository = LibraryRepository(storage: LocalStorageService());
  final library = LibraryViewModel(repository: repository);
  final account = AccountViewModel(
    cloud: CloudService(url: AppConfig.supabaseUrl, key: AppConfig.supabaseKey),
    repository: repository,
    library: library,
    sessionStore: LocalStorageService(fileName: 'cuenta.json'),
  );
  final lookup = BookLookupRepository(api: BookApiService());
  final invoices = InvoicePdfService();
  final appearance = AppearanceViewModel(
    store: LocalStorageService(fileName: 'preferencias.json'),
  );
  await appearance.load();

  runApp(GestorLibrosApp(
    library: library,
    lookup: lookup,
    invoices: invoices,
    account: account,
    appearance: appearance,
  ));
  await library.load();
  await account.init();
}
