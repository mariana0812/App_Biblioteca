import '../isbn.dart';
import '../models/invoice.dart';

/// Lee el texto de una factura (ya separado en renglones) y encuentra los
/// libros por su ISBN-13 (los códigos que empiezan por 978 o 979).
///
/// Funciona con facturas tipo Buscalibre, donde cada renglón es:
/// `ID  ISBN  DESCRIPCIÓN  Cantidad  UM  Precio  Desc.  Cargos  Bruto  Iva`
/// y, en general, con cualquier factura que ponga el ISBN en el renglón.
class InvoiceParser {
  const InvoiceParser();

  static final _isbn = RegExp(r'(?:^|\D)(97[89]\d{10})(?=\D|$)');
  static final _amount = RegExp(r'^(?:\d{1,3}(?:\.\d{3})+|\d+),\d{2}$');
  static final _number = RegExp(
    r'Factura[^\n:]*:\s*([A-Z0-9]{1,8}-?\d{3,})',
    caseSensitive: false,
  );
  static final _issueDate = RegExp(
    r'Fecha\s+de\s+(?:Expedici[oó]n|Emisi[oó]n)\s*:?\s*(\d{1,2})/(\d{1,2})/(\d{4})',
    caseSensitive: false,
  );
  static final _anyDate = RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4})');
  static final _company = RegExp(
    r'^(.*?\b(?:S\.?\s?A\.?\s?S\.?|LTDA\.?|S\.\s?A\.))(?=[\s,]|$)',
    caseSensitive: false,
  );

  ParsedInvoice parseText(String text) =>
      parseLines(text.split(RegExp(r'\r?\n')));

  ParsedInvoice parseLines(List<String> lines) {
    final items = <InvoiceItem>[];
    final seen = <String>{};

    for (final rawLine in lines) {
      final line = rawLine.replaceAll(RegExp(r'\s+'), ' ').trim();
      for (final m in _isbn.allMatches(line)) {
        final isbn = m.group(1)!;
        if (!Isbn.isValid13(isbn) || !seen.add(isbn)) continue;

        final titleWords = <String>[];
        final amounts = <double>[];
        for (final token in line.substring(m.end).split(' ')) {
          if (token.isEmpty) continue;
          if (_amount.hasMatch(token)) {
            amounts.add(_parseAmount(token));
          } else if (amounts.isEmpty) {
            titleWords.add(token);
          }
        }

        // El primer número suele ser la cantidad (1,00).
        var quantity = 1;
        var lineAmounts = amounts;
        if (amounts.length >= 2) {
          final q = amounts.first;
          if (q >= 1 && q <= 99 && q == q.roundToDouble()) {
            quantity = q.round();
            lineAmounts = amounts.sublist(1);
          }
        }
        // El total del renglón es el último valor distinto de cero
        // (en Buscalibre: "Bruto", ya con el descuento aplicado).
        final nonZero = lineAmounts.where((a) => a > 0).toList();
        final lineTotal = nonZero.isEmpty ? null : nonZero.last;

        items.add(InvoiceItem(
          isbn13: isbn,
          rawTitle: titleWords
              .join(' ')
              .replaceAll(RegExp(r'^[\s\-–]+|[\s\-–]+$'), ''),
          quantity: quantity,
          unitPrice: lineTotal == null ? null : lineTotal / quantity,
        ));
      }
    }

    final text = lines.join('\n');
    return ParsedInvoice(
      store: _findStore(lines),
      number: _number.firstMatch(text)?.group(1),
      date: _findDate(text),
      items: items,
    );
  }

  static double _parseAmount(String s) =>
      double.parse(s.replaceAll('.', '').replaceAll(',', '.'));

  static String? _findStore(List<String> lines) {
    for (final l in lines.take(40)) {
      final m = _company.firstMatch(l.trim());
      if (m == null) continue;
      final name = m.group(1)!.trim();
      if (name.toUpperCase().contains('BUSCALIBRE')) return 'Buscalibre';
      return name;
    }
    return null;
  }

  static DateTime? _findDate(String text) {
    final m = _issueDate.firstMatch(text) ?? _anyDate.firstMatch(text);
    if (m == null) return null;
    final d = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final y = int.parse(m.group(3)!);
    if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
    return DateTime(y, mo, d);
  }
}
