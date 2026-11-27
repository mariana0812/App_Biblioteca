import 'package:flutter/material.dart';

import '../../../domain/models/book.dart';

/// Portada del libro con respaldo: si no hay imagen, muestra un bloque de
/// color con el título.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.book,
    this.width,
    this.height,
    this.radius = 6,
    this.shadow = false,
  });

  final Book book;
  final double? width;
  final double? height;
  final double radius;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final url = book.coverUrl;
    final placeholder = _Placeholder(title: book.title);
    final image = (url == null || url.isEmpty)
        ? placeholder
        : Image.network(
            url,
            fit: BoxFit.cover,
            width: width,
            height: height,
            errorBuilder: (context, error, stack) => placeholder,
            loadingBuilder: (context, child, progress) => progress == null
                ? child
                : Container(color: Colors.black12),
          );

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: image,
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final hue = (title.hashCode % 360).abs().toDouble();
    final c1 = HSLColor.fromAHSL(1, hue, 0.35, 0.45).toColor();
    final c2 = HSLColor.fromAHSL(1, (hue + 40) % 360, 0.40, 0.28).toColor();
    return LayoutBuilder(
      builder: (context, constraints) {
        final small = constraints.maxWidth < 80;
        return Container(
          width: double.infinity,
          height: double.infinity,
          padding: EdgeInsets.all(small ? 4 : 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c1, c2],
            ),
          ),
          alignment: Alignment.center,
          child: small || title.isEmpty
              ? const Icon(Icons.menu_book, color: Colors.white70)
              : Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
        );
      },
    );
  }
}
