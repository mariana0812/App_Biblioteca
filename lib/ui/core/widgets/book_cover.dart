import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
        : !url.startsWith('http')
            ? Image.file(
                File(url),
                fit: BoxFit.cover,
                width: width,
                height: height,
                errorBuilder: (context, error, stack) => placeholder,
              )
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
                const BoxShadow(
                  color: Color(0x33281A0A),
                  blurRadius: 16,
                  offset: Offset(0, 8),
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

  static const _palette = [
    (Color(0xFF1F2D45), Color(0xFFF4E9D8), Color(0xFFD9774B)),
    (Color(0xFFEFE4CF), Color(0xFF3A2E22), Color(0xFF7A5A2E)),
    (Color(0xFF2E2B29), Color(0xFFEFE6D8), Color(0xFFB9512F)),
    (Color(0xFFE9DFC9), Color(0xFF8E2F1E), Color(0xFFB9512F)),
    (Color(0xFF3E4A33), Color(0xFFF1EADF), Color(0xFFC9B26B)),
    (Color(0xFFF4EBD9), Color(0xFF2B2420), Color(0xFFE8B83A)),
  ];

  @override
  Widget build(BuildContext context) {
    final (bg, fg, accent) = _palette[title.hashCode.abs() % _palette.length];
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 100.0;
        final small = w < 60;
        return Container(
          width: double.infinity,
          height: double.infinity,
          color: bg,
          padding: EdgeInsets.fromLTRB(w * .08, w * .14, w * .08, w * .08),
          child: small || title.isEmpty
              ? Icon(Icons.menu_book_outlined, color: fg.withValues(alpha: .8))
              : Column(
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.playfairDisplay(
                        color: fg,
                        fontSize: (w * .13).clamp(9.0, 26.0),
                        height: 1.1,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: w * .28,
                      height: w * .28,
                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
