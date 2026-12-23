import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../domain/models/book.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/book_cover.dart';
import '../../core/widgets/status_widgets.dart';
import '../account/view_models/account_view_model.dart';
import '../account/views/account_widgets.dart';
import '../book_edit/views/book_edit_screen.dart';
import '../invoice_import/views/invoice_import_screen.dart';
import '../library/view_models/library_view_model.dart';
import '../library/views/book_actions.dart';
import '../library/views/book_tiles.dart';
import '../library/views/library_screen.dart';
import '../library/views/reading_progress_card.dart';
import '../library/views/search_box.dart';
import '../settings/views/settings_screen.dart';
import '../settings/views/stats_screen.dart';

enum _Section { library, stats, settings }

/// Escritorio: menú lateral, biblioteca en cuadrícula y detalle rápido.
class DesktopShell extends StatefulWidget {
  const DesktopShell({super.key});

  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell> {
  _Section _section = _Section.library;

  void _go(_Section s) => setState(() => _section = s);

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).library;
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListenableBuilder(
            listenable: vm,
            builder: (context, _) => _Sidebar(
              vm: vm,
              section: _section,
              onLibrary: (view, status) {
                _go(_Section.library);
                vm.clearQuery();
                if (view == LibraryView.books) {
                  vm.setStatusFilter(status);
                } else {
                  vm.setView(view);
                }
              },
              onStats: () => _go(_Section.stats),
              onSettings: () => _go(_Section.settings),
            ),
          ),
          Expanded(
            child: switch (_section) {
              _Section.library => const _DesktopLibrary(),
              _Section.stats => const StatsScreen(),
              _Section.settings => const SettingsScreen(),
            },
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.vm,
    required this.section,
    required this.onLibrary,
    required this.onStats,
    required this.onSettings,
  });

  final LibraryViewModel vm;
  final _Section section;
  final void Function(LibraryView view, ReadingStatus? status) onLibrary;
  final VoidCallback onStats;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final inLibrary = section == _Section.library;
    bool isView(LibraryView v) => inLibrary && vm.view == v;
    bool isStatus(ReadingStatus? s) =>
        inLibrary && vm.view == LibraryView.books && vm.statusFilter == s;

    return Container(
      width: 252,
      decoration: BoxDecoration(
        color: AppColors.sidebar,
        border: Border(right: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 26, 16, 0),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: Image.asset('assets/icon/icono.png', width: 30, height: 30),
              ),
              const SizedBox(width: 10),
              Text('Biblioteca', style: AppTheme.serif(24)),
            ]),
          ),
          const _UserBlock(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                const _Label('Navegación'),
                _NavItem(
                  icon: Icons.local_library_outlined,
                  label: 'Biblioteca',
                  selected: isStatus(null),
                  onTap: () => onLibrary(LibraryView.books, null),
                ),
                _NavItem(
                  icon: Icons.folder_outlined,
                  label: 'Colecciones',
                  count: vm.collections.length,
                  selected: isView(LibraryView.collections),
                  onTap: () => onLibrary(LibraryView.collections, null),
                ),
                _NavItem(
                  icon: Icons.sell_outlined,
                  label: 'Etiquetas',
                  selected: isView(LibraryView.tags),
                  onTap: () => onLibrary(LibraryView.tags, null),
                ),
                const _Label('Lectura'),
                for (final (s, label) in const [
                  (ReadingStatus.pending, 'Por leer / Pendientes'),
                  (ReadingStatus.reading, 'Leyendo'),
                  (ReadingStatus.read, 'Leídos'),
                  (ReadingStatus.wishlist, 'Lista de deseos'),
                ])
                  _NavItem(
                    dot: StatusStyle.of(s).dot,
                    label: label,
                    count: vm.countFor(s),
                    countStyle: StatusStyle.of(s),
                    selected: isStatus(s),
                    onTap: () => onLibrary(LibraryView.books, s),
                  ),
                const _Label('Herramientas'),
                _NavItem(
                  icon: Icons.receipt_long_outlined,
                  label: 'Importar facturas (PDF)',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const InvoiceImportScreen()),
                  ),
                ),
                _NavItem(
                  icon: Icons.bar_chart,
                  label: 'Estadísticas y compras',
                  selected: section == _Section.stats,
                  onTap: onStats,
                ),
                _NavItem(
                  icon: Icons.settings_outlined,
                  label: 'Configuración',
                  selected: section == _Section.settings,
                  onTap: onSettings,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
            child: ReadingProgressCard(vm: vm, compact: true),
          ),
        ],
      ),
    );
  }
}

class _UserBlock extends StatelessWidget {
  const _UserBlock();

  @override
  Widget build(BuildContext context) {
    final account = AppScope.of(context).account;
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) {
        final title = !account.available
            ? 'Biblioteca local'
            : account.signedIn
                ? (account.email ?? 'Tu cuenta')
                : 'Sin cuenta';
        final subtitle = !account.signedIn
            ? (account.available ? 'Toca para iniciar sesión' : 'Solo en este equipo')
            : switch (account.status) {
                SyncStatus.syncing => 'Sincronizando…',
                SyncStatus.error => 'Error al sincronizar',
                SyncStatus.idle => describeLastSync(account.lastSync),
              };
        return Container(
          margin: const EdgeInsets.fromLTRB(14, 20, 14, 6),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            border: Border.symmetric(horizontal: BorderSide(color: AppColors.line)),
          ),
          child: InkWell(
            onTap: account.available && !account.signedIn ? () => openAccountScreen(context) : null,
            child: Row(children: [
              const AccountAvatar(size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 6),
        child: Text(text, style: TextStyle(fontSize: 12, color: AppColors.muted)),
      );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.onTap,
    this.icon,
    this.dot,
    this.count,
    this.countStyle,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? dot;
  final int? count;
  final StatusStyle? countStyle;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? AppColors.selected : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: selected
                ? BoxDecoration(
                    border: Border(left: BorderSide(color: AppColors.accent, width: 3)),
                  )
                : null,
            child: Row(children: [
              if (icon != null)
                Icon(icon, size: 19, color: selected ? AppColors.accent : AppColors.inkSoft)
              else if (dot != null)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 4.5),
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    )),
              ),
              if (count != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                  decoration: BoxDecoration(
                    color: countStyle?.bg ?? AppColors.track,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text('$count',
                      style: TextStyle(fontSize: 12, color: countStyle?.fg ?? AppColors.inkSoft)),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ Biblioteca

class _DesktopLibrary extends StatefulWidget {
  const _DesktopLibrary();

  @override
  State<_DesktopLibrary> createState() => _DesktopLibraryState();
}

class _DesktopLibraryState extends State<_DesktopLibrary> {

  String _heading(LibraryViewModel vm) => switch (vm.view) {
        LibraryView.collections => 'Colecciones',
        LibraryView.tags => 'Etiquetas',
        LibraryView.books => switch (vm.statusFilter) {
            null => vm.selectedCollection ?? 'Todos los libros',
            ReadingStatus.pending => 'Pendientes',
            ReadingStatus.reading => 'Leyendo',
            ReadingStatus.read => 'Leídos',
            ReadingStatus.wishlist => 'Lista de deseos',
          },
      };

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).library;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final selected = vm.selectedBook;
        final books = vm.visibleBooks;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 26, 28, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: 'Biblioteca / ', style: AppTheme.serif(28, color: AppColors.muted)),
                            TextSpan(text: _heading(vm), style: AppTheme.serif(28)),
                          ]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      FilledButton.icon(
                        style: AppTheme.filled().copyWith(
                          minimumSize: const WidgetStatePropertyAll(Size(0, 42)),
                        ),
                        onPressed: () => openAddBooks(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Agregar libro'),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    Row(children: [
                      SizedBox(
                        width: 440,
                        child: SearchBox(vm: vm, hint: 'Buscar por título, autor, colección o ISBN…'),
                      ),
                      const Spacer(),
                      GridListToggle(vm: vm),
                      const SizedBox(width: 10),
                      SortButton(vm: vm, long: true),
                    ]),
                    const SizedBox(height: 14),
                    _StatusTabs(vm: vm),
                    const SizedBox(height: 16),
                    Expanded(
                      child: switch (vm.view) {
                        LibraryView.collections => CollectionsView(vm: vm),
                        LibraryView.tags => TagsView(vm: vm),
                        LibraryView.books => books.isEmpty
                            ? EmptyLibrary(hasBooks: vm.allBooks.isNotEmpty)
                            : vm.gridView
                                ? BookGrid(
                                    books: books,
                                    minTile: 130,
                                    maxTile: 170,
                                    badgeOnTop: true,
                                    selectedId: selected?.id,
                                    padding: const EdgeInsets.only(bottom: 32, top: 4),
                                    onTap: (b) => vm.selectBook(b.id),
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.only(bottom: 32),
                                    itemCount: books.length,
                                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                                    itemBuilder: (context, i) => BookListTile(
                                      book: books[i],
                                      onTap: () => vm.selectBook(books[i].id),
                                      onAction: (a) => handleBookAction(context, books[i], a),
                                    ),
                                  ),
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (selected != null) _QuickPanel(book: selected, vm: vm),
          ],
        );
      },
    );
  }
}

class _StatusTabs extends StatelessWidget {
  const _StatusTabs({required this.vm});
  final LibraryViewModel vm;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, bool on, VoidCallback onTap) => InkWell(
          onTap: onTap,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: on ? AppColors.accent : Colors.transparent, width: 2),
              ),
            ),
            child: Text(label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                  color: on ? AppColors.ink : AppColors.inkSoft,
                )),
          ),
        );
    final books = vm.view == LibraryView.books;
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (label, status) in statusFilters(vm).take(4))
            tab(label, books && vm.statusFilter == status, () => vm.setStatusFilter(status)),
          tab('Colecciones', vm.view == LibraryView.collections, () => vm.setView(LibraryView.collections)),
          tab('Etiquetas', vm.view == LibraryView.tags, () => vm.setView(LibraryView.tags)),
        ]),
      ),
    );
  }
}

class _QuickPanel extends StatelessWidget {
  const _QuickPanel({required this.book, required this.vm});
  final Book book;
  final LibraryViewModel vm;

  @override
  Widget build(BuildContext context) {
    final p = book.purchase;
    return Container(
      width: 310,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border(left: BorderSide(color: AppColors.line)),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
        children: [
          Row(children: [
            const Expanded(
              child: Text('Detalle rápido', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            IconButton(
              tooltip: 'Cerrar detalle',
              onPressed: () => vm.selectBook(null),
              icon: const Icon(Icons.close, size: 18),
            ),
          ]),
          const SizedBox(height: 10),
          Container(
            height: 190,
            decoration: BoxDecoration(color: AppColors.sand, borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: BookCover(book: book, width: 104, height: 156, radius: 3, shadow: true),
          ),
          const SizedBox(height: 16),
          Text(book.title, textAlign: TextAlign.center, style: AppTheme.serif(21)),
          if (book.authors.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(book.authorsLabel,
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.inkSoft)),
            ),
          const SizedBox(height: 14),
          Center(
            child: StatusChip(
              book: book,
              onTap: () async {
                final updated = await pickStatus(context, book);
                if (updated != null) await vm.update(updated);
              },
            ),
          ),
          if (book.status == ReadingStatus.read) ...[
            const SizedBox(height: 8),
            Center(
              child: StarRating(
                rating: book.rating,
                size: 26,
                onChanged: (v) => vm.update(book.withRating(v)),
              ),
            ),
          ],
          if (book.status == ReadingStatus.reading) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: book.progress / 100,
                minHeight: 6,
                color: AppColors.accent,
                backgroundColor: AppColors.track,
              ),
            ),
          ],
          const Divider(height: 36),
          const Text('Información de compra', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (p == null || p.isEmpty)
            Text('Sin datos de compra. Puedes agregarlos al editar el libro.',
                style: TextStyle(fontSize: 13, color: AppColors.muted))
          else ...[
            if (p.store != null) _row('Tienda', p.store!),
            if (p.price != null) _row('Precio', formatMoney(p.price!)),
            if (p.date != null) _row('Fecha', formatDate(p.date!)),
            if (p.invoiceNumber != null) _row('Factura', p.invoiceNumber!),
          ],
          if (book.description != null) ...[
            const Divider(height: 32),
            Text(book.description!,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, height: 1.45, color: AppColors.inkSoft)),
          ],
          const SizedBox(height: 22),
          OutlinedButton(
            style: AppTheme.outlined(),
            onPressed: () => openBook(context, book),
            child: const Text('Ver ficha completa'),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<bool>(builder: (_) => BookEditScreen(book: book)),
            ),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Editar datos'),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: 13, color: AppColors.muted))),
          Text(value, style: const TextStyle(fontSize: 13)),
        ]),
      );
}
