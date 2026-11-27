import 'package:flutter/material.dart';

import '../../../../domain/models/book.dart';
import '../../../core/widgets/book_cover.dart';

enum BookAction { edit, addCopy, delete }

/// Renglón de la lista (vista de celular).
class BookListTile extends StatelessWidget {
  const BookListTile({
    super.key,
    required this.book,
    required this.onTap,
    required this.onBookmark,
    required this.onAction,
  });

  final Book book;
  final VoidCallback onTap;
  final VoidCallback onBookmark;
  final ValueChanged<BookAction> onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final details = [
      if (book.pageCount != null) '${book.pageCount} páginas',
      if (book.copies > 1) '${book.copies} copias',
    ].join(' · ');

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(book: book, width: 48, height: 72, radius: 4),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title.isEmpty ? '(Sin título)' : book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (book.authors.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          book.authorsLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    if (details.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          details,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: Colors.black54),
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton(
                    tooltip: book.bookmarked ? 'Quitar marcador' : 'Marcar',
                    icon: Icon(
                      book.bookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: book.bookmarked
                          ? theme.colorScheme.primary
                          : Colors.black45,
                    ),
                    onPressed: onBookmark,
                  ),
                  BookActionsMenu(onAction: onAction),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta con portada (vista de escritorio).
class BookGridTile extends StatelessWidget {
  const BookGridTile({
    super.key,
    required this.book,
    required this.onTap,
    required this.onBookmark,
  });

  final Book book;
  final VoidCallback onTap;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: BookCover(book: book, radius: 8, shadow: true),
                  ),
                  Positioned(
                    left: 6,
                    bottom: 6,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: onBookmark,
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: Icon(
                            book.bookmarked
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              book.title.isEmpty ? '(Sin título)' : book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              book.authorsLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class BookActionsMenu extends StatelessWidget {
  const BookActionsMenu({super.key, required this.onAction, this.color});

  final ValueChanged<BookAction> onAction;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<BookAction>(
      tooltip: 'Más opciones',
      icon: Icon(Icons.more_horiz, color: color),
      onSelected: onAction,
      itemBuilder: (context) => const [
        PopupMenuItem(value: BookAction.edit, child: Text('Editar')),
        PopupMenuItem(value: BookAction.addCopy, child: Text('Sumar una copia')),
        PopupMenuItem(value: BookAction.delete, child: Text('Eliminar')),
      ],
    );
  }
}
