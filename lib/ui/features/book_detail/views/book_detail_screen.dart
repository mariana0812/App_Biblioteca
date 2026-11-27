import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../domain/models/book.dart';
import '../../../core/format.dart';
import '../../../core/widgets/book_cover.dart';
import '../../library/views/book_actions.dart';
import '../../library/views/book_tiles.dart';

/// Detalle del libro con fondo tomado del color de la portada.
class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({super.key, required this.bookId});

  final String bookId;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  static const _fallbackColor = Color(0xFF2C4A6E);

  Color? _coverColor;
  String? _colorFor;
  bool _expanded = false;

  Future<void> _loadColor(String? url) async {
    if (url == null || url.isEmpty || url == _colorFor) return;
    _colorFor = url;
    try {
      final scheme = await ColorScheme.fromImageProvider(
        provider: NetworkImage(url),
      );
      if (mounted) setState(() => _coverColor = scheme.primary);
    } catch (_) {
      // Sin color: se queda el azul por defecto.
    }
  }

  Future<void> _onAction(Book book, BookAction action) async {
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
        _loadColor(book.coverUrl);

        final base = _coverColor ?? _fallbackColor;
        final top = Color.lerp(base, Colors.black, 0.15)!;
        final bottom = Color.lerp(base, Colors.black, 0.80)!;

        return Scaffold(
          backgroundColor: bottom,
          appBar: AppBar(
            backgroundColor: top,
            foregroundColor: Colors.white,
            title: const Text('Detalle del libro'),
            actions: [
              BookActionsMenu(
                color: Colors.white,
                onAction: (a) => _onAction(book, a),
              ),
            ],
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [top, bottom],
                stops: const [0, 0.75],
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
                  children: _content(book, library.toggleBookmark),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _content(Book book, Future<void> Function(Book) toggleBookmark) {
    const white70 = TextStyle(color: Colors.white70, fontSize: 14);
    final p = book.purchase;
    final description = book.description;
    final longDescription = (description?.length ?? 0) > 320;

    return [
      Center(
        child: SizedBox(
          width: 210,
          height: 315,
          child: Stack(
            children: [
              Positioned.fill(
                child: BookCover(book: book, radius: 8, shadow: true),
              ),
              Positioned(
                left: 10,
                bottom: 10,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => toggleBookmark(book),
                    child: Padding(
                      padding: const EdgeInsets.all(7),
                      child: Icon(
                        book.bookmarked ? Icons.bookmark : Icons.bookmark_border,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 28),
      Text(
        book.title.isEmpty ? '(Sin título)' : book.title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.25,
        ),
      ),
      if (book.authors.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text(
          book.authors.length > 1 ? 'Autores' : 'Autor',
          textAlign: TextAlign.center,
          style: white70,
        ),
        const SizedBox(height: 4),
        Text(
          book.authorsLabel,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
      ],
      _GlassCard(
        child: Column(
          children: [
            Text(
              ['Libro', if (book.pageCount != null) '${book.pageCount} páginas']
                  .join('  ·  '),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(child: _Identifier(label: 'ISBN 13', value: book.isbn13)),
                  const VerticalDivider(color: Colors.white24, width: 24),
                  Expanded(child: _Identifier(label: 'ISBN 10', value: book.isbn10)),
                ],
              ),
            ),
          ],
        ),
      ),
      _GlassCard(
        title: 'Información',
        child: Column(
          children: [
            _InfoRow('Editorial', book.publisher),
            _InfoRow('Publicado', book.publishedDate),
            _InfoRow('Copias', '${book.copies}'),
            _InfoRow('Colección', book.collection),
            if (book.tags.isNotEmpty) _InfoRow('Etiquetas', book.tags.join(', ')),
            _InfoRow('Añadido', formatIsoDate(book.addedAt)),
          ],
        ),
      ),
      if (p != null && !p.isEmpty)
        _GlassCard(
          title: 'Compra',
          child: Column(
            children: [
              _InfoRow('Tienda', p.store),
              _InfoRow('Factura', p.invoiceNumber),
              _InfoRow('Fecha', p.date == null ? null : formatDate(p.date!)),
              _InfoRow('Precio', p.price == null ? null : formatMoney(p.price!)),
            ],
          ),
        ),
      if (description != null && description.isNotEmpty)
        _GlassCard(
          title: 'Descripción',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: Text(
                  description,
                  maxLines: _expanded || !longDescription ? null : 7,
                  overflow: _expanded || !longDescription
                      ? TextOverflow.visible
                      : TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.45,
                  ),
                ),
              ),
              if (longDescription)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => setState(() => _expanded = !_expanded),
                  child: Text(_expanded ? 'Mostrar menos' : 'Mostrar más'),
                ),
            ],
          ),
        ),
      if (book.notes != null && book.notes!.isNotEmpty)
        _GlassCard(
          title: 'Notas',
          child: Text(
            book.notes!,
            style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4),
          ),
        ),
    ];
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({this.title, required this.child});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Divider(color: Colors.white24, height: 28),
          ],
          child,
        ],
      ),
    );
  }
}

class _Identifier extends StatelessWidget {
  const _Identifier({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 6),
        SelectableText(
          value ?? '—',
          style: const TextStyle(color: Colors.white, fontSize: 17),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              '$label:',
              style: const TextStyle(color: Colors.white70, fontSize: 15),
            ),
          ),
          Expanded(
            child: Text(
              (value == null || value!.isEmpty) ? '—' : value!,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
