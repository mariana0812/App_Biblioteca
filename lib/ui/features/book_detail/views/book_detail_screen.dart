import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../domain/models/book.dart';
import '../../../core/cover_picker.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/widgets/status_widgets.dart';
import '../../library/views/book_actions.dart';
import '../../library/views/book_tiles.dart';

/// Ficha completa del libro.
class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({super.key, required this.bookId});

  final String bookId;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  bool _expanded = false;
  bool _searching = false;

  Future<void> _findMissing(Book book) async {
    final scope = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _searching = true);
    try {
      final after = await scope.lookup.completeMissing(book);
      final current = scope.library.byId(book.id);
      if (current != null) await scope.library.update(after);
      if (after.description == null) {
        messenger.showSnackBar(const SnackBar(
          content: Text('No encontré descripción en línea. Prueba "Ver en Buscalibre" y pégala en Editar datos.'),
        ));
      }
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('No pude conectarme para buscar datos.')));
    }
    if (mounted) setState(() => _searching = false);
  }

  Future<void> _act(Book book, BookAction action) async {
    final deleted = await handleBookAction(context, book, action);
    if (deleted && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context).library;
    return ListenableBuilder(
      listenable: library,
      builder: (context, _) {
        final book = library.byId(widget.bookId);
        if (book == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Este libro ya no está en tu biblioteca.')),
          );
        }
        final read = book.status == ReadingStatus.read;
        final details = [
          if (book.publisher != null) book.publisher!,
          if (book.year != null) book.year!,
          if (book.pageCount != null) '${book.pageCount} páginas',
        ].join(' · ');
        final description = book.description;
        final longDescription = (description?.length ?? 0) > 280;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detalle'),
            actions: [
              IconButton(
                tooltip: 'Estoy leyéndolo',
                icon: const Icon(Icons.auto_stories_outlined),
                onPressed: () async {
                  final progress = await pickProgress(context, book.progress);
                  if (progress != null) {
                    await library.setStatus(book, ReadingStatus.reading, progress: progress);
                  }
                },
              ),
              IconButton(
                tooltip: book.bookmarked ? 'Quitar marcador' : 'Marcar',
                icon: Icon(book.bookmarked ? Icons.bookmark : Icons.bookmark_border),
                onPressed: () => library.toggleBookmark(book),
              ),
              BookActionsMenu(color: AppColors.ink, onAction: (a) => _act(book, a)),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  Container(
                    height: 260,
                    color: AppColors.sandDeep,
                    alignment: Alignment.center,
                    child: BookCover(book: book, width: 144, height: 216, radius: 4, shadow: true),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                    child: Column(
                      children: [
                        Text(book.title.isEmpty ? '(Sin título)' : book.title,
                            textAlign: TextAlign.center,
                            style: AppTheme.serif(26, weight: FontWeight.w600)),
                        if (book.authors.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(book.authorsLabel,
                                textAlign: TextAlign.center,
                                style: AppTheme.serif(18, color: AppColors.inkSoft)),
                          ),
                        if (details.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(details,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13, color: AppColors.muted)),
                          ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            StatusChip(
                              book: book,
                              onTap: () async {
                                final updated = await pickStatus(context, book);
                                if (updated != null) await library.update(updated);
                              },
                            ),
                            _Tag(book.collection),
                            _Tag('${book.copies} ${book.copies == 1 ? 'ejemplar' : 'ejemplares'}'),
                            for (final t in book.tags) _Tag(t),
                          ],
                        ),
                        if (book.status == ReadingStatus.read) ...[
                          const SizedBox(height: 12),
                          StarRating(
                            rating: book.rating,
                            size: 30,
                            onChanged: (v) => library.update(book.withRating(v)),
                          ),
                          if (book.rating == null)
                            Text('¿Qué te pareció? Toca las estrellas',
                                style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
                        ],
                        if (book.status == ReadingStatus.reading) ...[
                          const SizedBox(height: 14),
                          Row(children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: book.progress / 100,
                                  minHeight: 6,
                                  color: AppColors.accent,
                                  backgroundColor: AppColors.track,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text('${book.progress} %', style: const TextStyle(fontSize: 13)),
                          ]),
                        ],
                      ],
                    ),
                  ),
                  if (description == null || description.isEmpty)
                    Container(
                      margin: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.line),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Este libro aún no tiene descripción.',
                              style: TextStyle(fontSize: 14, color: AppColors.inkSoft)),
                          const SizedBox(height: 10),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            OutlinedButton.icon(
                              style: AppTheme.outlined(),
                              onPressed: _searching ? null : () => _findMissing(book),
                              icon: _searching
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.auto_fix_high, size: 18),
                              label: const Text('Buscar datos que faltan'),
                            ),
                            OutlinedButton.icon(
                              style: AppTheme.outlined(),
                              onPressed: () => openInBuscalibre(context, book),
                              icon: const Icon(Icons.open_in_new, size: 18),
                              label: const Text('Ver en Buscalibre'),
                            ),
                          ]),
                        ],
                      ),
                    ),
                  if (description != null && description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Descripción',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            alignment: Alignment.topCenter,
                            child: Text(
                              description,
                              maxLines: _expanded || !longDescription ? null : 5,
                              overflow: _expanded || !longDescription
                                  ? TextOverflow.visible
                                  : TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 14, height: 1.5, color: AppColors.ink),
                            ),
                          ),
                          if (longDescription)
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.accentText,
                                padding: EdgeInsets.zero,
                              ),
                              onPressed: () => setState(() => _expanded = !_expanded),
                              child: Text(_expanded ? 'Ver menos' : 'Ver más'),
                            ),
                        ],
                      ),
                    ),
                  Container(
                    margin: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.panel,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Información de compra',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        _PurchaseGrid(book: book),
                      ],
                    ),
                  ),
                  if (book.notes != null && book.notes!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Notas', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Text(book.notes!, style: const TextStyle(height: 1.45)),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                    child: Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: AppTheme.outlined(),
                          onPressed: () => library.setStatus(
                            book,
                            read ? ReadingStatus.pending : ReadingStatus.read,
                          ),
                          icon: Icon(read ? Icons.undo : Icons.check, size: 18),
                          label: Text(read ? 'Marcar pendiente' : 'Marcar como leído'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: AppTheme.outlined(),
                          onPressed: () => _act(book, BookAction.edit),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Editar datos'),
                        ),
                      ),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: AppColors.sand, borderRadius: BorderRadius.circular(15)),
        // widthFactor 1: la etiqueta mide lo que su texto, no todo el ancho.
        child: Center(widthFactor: 1, child: Text(text, style: const TextStyle(fontSize: 12.5))),
      );
}

class _PurchaseGrid extends StatelessWidget {
  const _PurchaseGrid({required this.book});
  final Book book;

  @override
  Widget build(BuildContext context) {
    final p = book.purchase;
    final items = <(String, String)>[
      if (p?.store != null) ('Tienda', p!.store!),
      if (p?.invoiceNumber != null) ('Factura', p!.invoiceNumber!),
      if (p?.date != null) ('Fecha', formatDate(p!.date!)),
      if (p?.price != null) ('Precio', formatMoney(p!.price!)),
      if (book.isbn13 != null) ('ISBN', book.isbn13!),
      if (book.isbn10 != null) ('ISBN 10', book.isbn10!),
    ];
    if (p == null || p.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sin datos de compra. Agrégalos con "Editar datos".',
              style: TextStyle(fontSize: 13, color: AppColors.muted)),
          if (book.isbn13 != null) ...[
            const SizedBox(height: 8),
            SelectableText('ISBN: ${book.isbn13}', style: const TextStyle(fontSize: 13)),
          ],
        ],
      );
    }
    return Wrap(
      runSpacing: 8,
      children: [
        for (final (label, value) in items)
          FractionallySizedBox(
            widthFactor: label.startsWith('ISBN') ? 1 : .5,
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '$label: ', style: TextStyle(color: AppColors.muted)),
              TextSpan(text: value),
            ]), style: const TextStyle(fontSize: 13.5)),
          ),
      ],
    );
  }
}
