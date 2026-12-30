import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../domain/models/book.dart';
import '../../../core/platform.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/book_cover.dart';
import '../../book_edit/views/book_edit_screen.dart';
import '../../invoice_import/views/invoice_import_screen.dart';
import '../view_models/search_view_model.dart';
import 'isbn_screen.dart';

/// Agregar libros: buscar por título o autor, escanear el código de barras,
/// importar una factura o escribirlo a mano.
class AddBooksScreen extends StatefulWidget {
  const AddBooksScreen({super.key});

  @override
  State<AddBooksScreen> createState() => _AddBooksScreenState();
}

class _AddBooksScreenState extends State<AddBooksScreen> {
  final _controller = TextEditingController();
  SearchViewModel? _vm;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _vm ??= SearchViewModel(lookup: AppScope.of(context).lookup);
  }

  @override
  void dispose() {
    _controller.dispose();
    _vm?.dispose();
    super.dispose();
  }

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _add(Book book, {ReadingStatus? status}) async {
    final messenger = ScaffoldMessenger.of(context);
    final draft = status == null ? book : book.copyWith(status: status);
    final library = AppScope.of(context).library;
    final wish = library.wishFor(draft);
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BookEditScreen(book: draft, isNew: true)),
    );
    if (saved == true) {
      messenger.showSnackBar(SnackBar(
        content: Text(status == ReadingStatus.wishlist
            ? '«${book.title}» quedó en tu lista de deseos'
            : wish != null && !(library.byId(wish.id)?.owned == false)
                ? '«${book.title}» pasó de tu lista de deseos a tu biblioteca'
                : '«${book.title}» quedó en tu biblioteca'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = _vm!;
    final library = AppScope.of(context).library;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Agregar libros'),
            Text('Busca por título, autor o escanea tu factura',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: AppColors.muted)),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListenableBuilder(
            listenable: vm,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                TextField(
                  controller: _controller,
                  autofocus: !isMobile,
                  textInputAction: TextInputAction.search,
                  onSubmitted: vm.search,
                  decoration: AppTheme.searchField('Buscar por título o autor…').copyWith(
                    suffixIcon: IconButton(
                      tooltip: 'Buscar',
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () => vm.search(_controller.text),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: 6, left: 4),
                  child: Text('Datos de Google Books y Open Library',
                      style: TextStyle(fontSize: 12, color: AppColors.muted)),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: _Tile(
                      icon: Icons.qr_code_scanner,
                      label: isMobile ? 'Escanear código de barras' : 'ISBN o código de barras',
                      onTap: () => _push(const IsbnScreen()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Tile(
                      icon: Icons.receipt_long_outlined,
                      label: 'Importar factura (PDF)',
                      onTap: () => _push(const InvoiceImportScreen()),
                    ),
                  ),
                ]),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: AppColors.accentText),
                    onPressed: () => _add(Book.blank()),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Agregar a mano'),
                  ),
                ),
                const SizedBox(height: 4),
                if (vm.loading)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (vm.error != null)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(vm.error!, textAlign: TextAlign.center),
                  )
                else if (vm.searched && vm.results.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No encontré resultados. Prueba con otras palabras o agrégalo a mano.',
                        textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                  )
                else if (vm.results.isNotEmpty) ...[
                  Text('Resultados (${vm.results.length})',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  for (final book in vm.results)
                    _ResultRow(
                      book: book,
                      owned: library.ownedByIsbn(book.isbn13) != null,
                      wished: library.wishFor(book) != null,
                      onAdd: () => _add(book),
                      onWish: () => _add(book, status: ReadingStatus.wishlist),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.sand,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 84,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: AppColors.accent),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.book,
    required this.owned,
    required this.wished,
    required this.onAdd,
    required this.onWish,
  });

  final Book book;
  final bool owned;
  final bool wished;
  final VoidCallback onAdd;
  final VoidCallback onWish;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (book.authors.isNotEmpty) book.authorsLabel,
      if (book.year != null) book.year!,
      if (book.publisher != null) book.publisher!,
    ].join(' · ');
    return InkWell(
      onTap: onAdd,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
        child: Row(children: [
          BookCover(book: book, width: 44, height: 66, radius: 3, shadow: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                if (subtitle.isNotEmpty)
                  Text(subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: AppColors.inkSoft)),
                if (wished && !owned)
                  Text('En tu lista de deseos',
                      style: TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w500)),
                if (owned)
                  Text('Ya lo tienes',
                      style: TextStyle(fontSize: 12, color: AppColors.warn, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'A la lista de deseos',
            onPressed: onWish,
            icon: Icon(Icons.bookmark_add_outlined, color: AppColors.muted),
          ),
          IconButton(
            tooltip: 'Agregar a mi biblioteca',
            onPressed: onAdd,
            icon: Icon(Icons.add_circle_outline, color: AppColors.accent),
          ),
        ]),
      ),
    );
  }
}
