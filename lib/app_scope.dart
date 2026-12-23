import 'package:flutter/widgets.dart';

import 'data/repositories/book_lookup_repository.dart';
import 'data/services/invoice_pdf_service.dart';
import 'ui/features/account/view_models/account_view_model.dart';
import 'ui/features/library/view_models/library_view_model.dart';
import 'ui/features/settings/view_models/appearance_view_model.dart';

/// Pone las dependencias de la app al alcance de cualquier pantalla:
/// `AppScope.of(context).library`.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.library,
    required this.lookup,
    required this.invoices,
    required this.account,
    required this.appearance,
    required super.child,
  });

  final LibraryViewModel library;
  final BookLookupRepository lookup;
  final InvoicePdfService invoices;
  final AccountViewModel account;
  final AppearanceViewModel appearance;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No hay un AppScope encima de este widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
