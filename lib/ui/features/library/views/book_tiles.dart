import 'package:flutter/material.dart';

import '../../../../domain/models/book.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/widgets/status_widgets.dart';

enum BookAction { edit, status, addCopy, delete }

/// "96 págs · Buscalibre"
String bookMeta(Book book) => [
      if (book.pageCount != null) '${book.pageCount} págs',
      if (book.purchase?.store != null) book.purchase!.store!,
      if (book.copies > 1) '${book.copies} copias',
    ].join(' · ');

/// Portada con su estado, título y autor (vista de cuadrícula).
class BookGridTile extends StatelessWidget {
  const BookGridTile({
    super.key,
    required this.book,
    required this.onTap,
    this.selected = false,
    this.badgeOnTop = false,
  });

  final Book book;
  final VoidCallback onTap;
  final bool selected;

  /// En escritorio la pastilla va arriba a la derecha; en el celular, abajo.
  final bool badgeOnTop;

  @override
  Widget build(BuildContext context) {
    final meta = bookMeta(book);
    final showBadge = book.status != ReadingStatus.read || badgeOnTop;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 2 / 3,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                border: selected
                    ? Border.all(color: AppColors.accent, width: 3)
                    : null,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  BookCover(book: book, radius: 4, shadow: true),
                  if (showBadge)
                    Positioned(
                      top: badgeOnTop ? 6 : null,
                      right: 6,
                      left: badgeOnTop ? null : 6,
                      bottom: badgeOnTop ? null : 6,
                      child: Align(
                        alignment: badgeOnTop ? Alignment.topRight : Alignment.bottomCenter,
                        child: StatusChip(book: book, small: true),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            book.title.isEmpty ? '(Sin título)' : book.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.25),
          ),
          if (book.authors.isNotEmpty)
            Text(
              book.authorsLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: AppColors.inkSoft, fontStyle: FontStyle.italic),
            ),
          if (book.rating != null)
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: StarRating(rating: book.rating, size: 12),
            )
          else if (meta.isNotEmpty)
            Text(
              meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
        ],
      ),
    );
  }
}

/// Renglón de la vista de lista.
class BookListTile extends StatelessWidget {
  const BookListTile({
    super.key,
    required this.book,
    required this.onTap,
    required this.onAction,
  });

  final Book book;
  final VoidCallback onTap;
  final ValueChanged<BookAction> onAction;

  @override
  Widget build(BuildContext context) {
    final meta = bookMeta(book);
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(book: book, width: 48, height: 72, radius: 3, shadow: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title.isEmpty ? '(Sin título)' : book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    if (book.authors.isNotEmpty)
                      Text(book.authorsLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: AppColors.inkSoft, fontSize: 13)),
                    if (meta.isNotEmpty)
                      Text(meta, style: TextStyle(color: AppColors.muted, fontSize: 12)),
                    const SizedBox(height: 6),
                    Row(children: [
                      StatusChip(book: book, small: true),
                      if (book.rating != null) ...[
                        const SizedBox(width: 8),
                        StarRating(rating: book.rating, size: 14),
                      ],
                    ]),
                  ],
                ),
              ),
              BookActionsMenu(onAction: onAction),
            ],
          ),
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
      icon: Icon(Icons.more_horiz, color: color ?? AppColors.muted),
      onSelected: onAction,
      itemBuilder: (context) => const [
        PopupMenuItem(value: BookAction.status, child: Text('Cambiar estado')),
        PopupMenuItem(value: BookAction.edit, child: Text('Editar')),
        PopupMenuItem(value: BookAction.addCopy, child: Text('Sumar una copia')),
        PopupMenuItem(value: BookAction.delete, child: Text('Eliminar')),
      ],
    );
  }
}
