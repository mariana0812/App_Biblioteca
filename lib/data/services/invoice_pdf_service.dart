import 'dart:io';

import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../domain/models/invoice.dart';
import '../../domain/use_cases/invoice_parser.dart';

/// Extrae el texto de una factura en PDF y se lo pasa a [InvoiceParser].
///
/// Muchas facturas electrónicas dibujan cada palabra por separado y en
/// desorden, así que se reconstruyen los renglones a partir de la posición
/// de cada palabra en la página.
class InvoicePdfService {
  InvoicePdfService({InvoiceParser parser = const InvoiceParser()})
      : _parser = parser;

  final InvoiceParser _parser;

  Future<ParsedInvoice> parseFile(String path) async =>
      parseBytes(await File(path).readAsBytes());

  ParsedInvoice parseBytes(List<int> bytes) {
    final document = PdfDocument(inputBytes: bytes);
    try {
      final extractor = PdfTextExtractor(document);
      final parsed = _parser.parseLines(_rows(extractor.extractTextLines()));
      if (parsed.items.isNotEmpty) return parsed;

      // Plan B: texto plano. Encuentra los ISBN aunque no siempre el título.
      final fallback = _parser.parseText(extractor.extractText());
      return ParsedInvoice(
        store: parsed.store ?? fallback.store,
        number: parsed.number ?? fallback.number,
        date: parsed.date ?? fallback.date,
        items: fallback.items,
      );
    } finally {
      document.dispose();
    }
  }

  List<String> _rows(List<TextLine> lines) {
    final words = <_Word>[];
    for (final line in lines) {
      final ws = line.wordCollection;
      if (ws.isEmpty) {
        final b = line.bounds;
        if (line.text.trim().isNotEmpty) {
          words.add(_Word(line.pageIndex, b.left, (b.top + b.bottom) / 2,
              b.height, line.text.trim()));
        }
        continue;
      }
      for (final w in ws) {
        final text = w.text.trim();
        if (text.isEmpty) continue;
        final b = w.bounds;
        words.add(
            _Word(line.pageIndex, b.left, (b.top + b.bottom) / 2, b.height, text));
      }
    }

    words.sort((a, b) {
      final page = a.page.compareTo(b.page);
      if (page != 0) return page;
      final y = a.cy.compareTo(b.cy);
      return y != 0 ? y : a.x.compareTo(b.x);
    });

    final rows = <List<_Word>>[];
    for (final w in words) {
      if (rows.isNotEmpty) {
        final row = rows.last;
        final avgY = row.fold<double>(0, (s, e) => s + e.cy) / row.length;
        final minH = row.first.h < w.h ? row.first.h : w.h;
        final tolerance = minH * 0.5 < 2 ? 2.0 : minH * 0.5;
        if (row.first.page == w.page && (w.cy - avgY).abs() <= tolerance) {
          row.add(w);
          continue;
        }
      }
      rows.add([w]);
    }

    return [
      for (final row in rows)
        (row..sort((a, b) => a.x.compareTo(b.x))).map((w) => w.text).join(' '),
    ];
  }
}

class _Word {
  _Word(this.page, this.x, this.cy, this.h, this.text);
  final int page;
  final double x;
  final double cy;
  final double h;
  final String text;
}
