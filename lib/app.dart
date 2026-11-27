import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'data/repositories/book_lookup_repository.dart';
import 'data/services/invoice_pdf_service.dart';
import 'ui/core/theme.dart';
import 'ui/features/home/home_shell.dart';
import 'ui/features/library/view_models/library_view_model.dart';

class GestorLibrosApp extends StatelessWidget {
  const GestorLibrosApp({
    super.key,
    required this.library,
    required this.lookup,
    required this.invoices,
  });

  final LibraryViewModel library;
  final BookLookupRepository lookup;
  final InvoicePdfService invoices;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      library: library,
      lookup: lookup,
      invoices: invoices,
      child: MaterialApp(
        title: 'Mi biblioteca',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const HomeShell(),
      ),
    );
  }
}
