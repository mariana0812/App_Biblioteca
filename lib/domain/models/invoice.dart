import '../text_utils.dart';

/// Un renglón de la factura que corresponde a un libro.
class InvoiceItem {
  const InvoiceItem({
    required this.isbn13,
    required this.rawTitle,
    this.quantity = 1,
    this.unitPrice,
  });

  final String isbn13;

  /// Descripción tal como aparece en la factura,
  /// p. ej. "SIETE BREVES LECCIONES DE FISICA - CARLO ROVELLI".
  final String rawTitle;
  final int quantity;

  /// Precio pagado por ejemplar (después de descuentos).
  final double? unitPrice;

  /// Título deducido de la factura; se usa solo si no hay datos en línea.
  String get guessedTitle {
    final t = rawTitle.split(' - ').first.trim();
    return t.isEmpty ? 'Libro ISBN $isbn13' : sentenceCase(t);
  }

  String? get guessedAuthor {
    final parts = rawTitle.split(' - ');
    if (parts.length < 2 || parts[1].trim().isEmpty) return null;
    return titleCase(parts[1]);
  }
}

class ParsedInvoice {
  const ParsedInvoice({
    this.store,
    this.number,
    this.date,
    this.items = const [],
  });

  final String? store;
  final String? number;
  final DateTime? date;
  final List<InvoiceItem> items;
}
