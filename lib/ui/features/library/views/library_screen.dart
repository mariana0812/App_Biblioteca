import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../domain/models/book.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/dialogs.dart';
import '../../account/view_models/account_view_model.dart';
import '../../account/views/account_widgets.dart';
import '../../add_book/views/add_books_screen.dart';
import '../../book_detail/views/book_detail_screen.dart';
import '../view_models/library_view_model.dart';
import 'book_actions.dart';
import 'book_tiles.dart';

void openBook(BuildContext context, Book book) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => BookDetailScreen(bookId: book.id)),
  );
}

void openAddBooks(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const AddBooksScreen()),
  );
}

/// Biblioteca en el celular (y en ventanas angostas).
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).library;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Scaffold(
        floatingActionButton: FloatingActionButton(
          tooltip: 'Agregar libros',
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          shape: const CircleBorder(),
          onPressed: () => openAddBooks(context),
          child: const Icon(Icons.add),
        ),
        body: SafeArea(
          bottom: false,
          child: vm.loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 14, 0),
                      child: Row(
                        children: [
                          Expanded(child: Text('Biblioteca', style: AppTheme.serif(30))),
                          const AccountAvatar(),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      child: TextField(
                        controller: _search,
                        onChanged: vm.setQuery,
                        decoration: AppTheme.searchField('Buscar título, autor, colección…'),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: ViewSwitcher(vm: vm),
                    ),
                    Expanded(
                      child: switch (vm.view) {
                        LibraryView.collections => CollectionsView(vm: vm),
                        LibraryView.books => _BooksView(vm: vm),
                        LibraryView.tags => TagsView(vm: vm),
                      },
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Libros / Colecciones / Etiquetas.
class ViewSwitcher extends StatelessWidget {
  const ViewSwitcher({super.key, required this.vm});
  final LibraryViewModel vm;

  @override
  Widget build(BuildContext context) {
    Widget seg(String label, LibraryView v) {
      final on = vm.view == v;
      return Expanded(
        child: Semantics(
          selected: on,
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: () => vm.setView(v),
            child: Container(
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? AppColors.card : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
                boxShadow: on
                    ? const [BoxShadow(color: Color(0x1F3C2814), blurRadius: 3, offset: Offset(0, 1))]
                    : null,
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                  color: on ? AppColors.ink : AppColors.inkSoft,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: AppColors.sand, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        seg('Libros', LibraryView.books),
        seg('Colecciones', LibraryView.collections),
        seg('Etiquetas', LibraryView.tags),
      ]),
    );
  }
}

class _BooksView extends StatelessWidget {
  const _BooksView({required this.vm});
  final LibraryViewModel vm;

  @override
  Widget build(BuildContext context) {
    final books = vm.visibleBooks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              CollectionFilterButton(vm: vm),
              const SizedBox(width: 8),
              SortButton(vm: vm),
              const Spacer(),
              GridListToggle(vm: vm),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
            children: [
              for (final entry in statusFilters(vm))
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(entry.$1),
                    selected: vm.statusFilter == entry.$2,
                    showCheckmark: false,
                    selectedColor: const Color(0xFFF6E1D8),
                    backgroundColor: AppColors.card,
                    side: const BorderSide(color: AppColors.line),
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      color: vm.statusFilter == entry.$2 ? const Color(0xFF9A3F22) : AppColors.inkSoft,
                    ),
                    onSelected: (_) => vm.setStatusFilter(entry.$2),
                  ),
                ),
            ],
          ),
        ),
        if (vm.selectedTag != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InputChip(
                avatar: const Icon(Icons.sell_outlined, size: 18),
                label: Text(vm.selectedTag!),
                onDeleted: () => vm.selectTag(null),
              ),
            ),
          ),
        Expanded(
          child: books.isEmpty
              ? EmptyLibrary(hasBooks: vm.allBooks.isNotEmpty)
              : vm.gridView
                  ? BookGrid(
                      books: books,
                      minTile: 100,
                      maxTile: 150,
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 96),
                      onTap: (b) => openBook(context, b),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 96),
                      itemCount: books.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => BookListTile(
                        book: books[i],
                        onTap: () => openBook(context, books[i]),
                        onAction: (a) => handleBookAction(context, books[i], a),
                      ),
                    ),
        ),
      ],
    );
  }
}

/// (etiqueta, filtro) para los chips de estado.
List<(String, ReadingStatus?)> statusFilters(LibraryViewModel vm) => [
      ('Todos (${vm.ownedBooks.length})', null),
      ('Pendientes (${vm.countFor(ReadingStatus.pending)})', ReadingStatus.pending),
      ('Leyendo (${vm.countFor(ReadingStatus.reading)})', ReadingStatus.reading),
      ('Leídos (${vm.countFor(ReadingStatus.read)})', ReadingStatus.read),
      ('Deseos (${vm.countFor(ReadingStatus.wishlist)})', ReadingStatus.wishlist),
    ];

/// Cuadrícula de portadas que se adapta al ancho.
class BookGrid extends StatelessWidget {
  const BookGrid({
    super.key,
    required this.books,
    required this.onTap,
    this.minTile = 110,
    this.maxTile = 170,
    this.padding = EdgeInsets.zero,
    this.selectedId,
    this.badgeOnTop = false,
  });

  final List<Book> books;
  final ValueChanged<Book> onTap;
  final double minTile;
  final double maxTile;
  final EdgeInsets padding;
  final String? selectedId;
  final bool badgeOnTop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 14.0;
        final usable = constraints.maxWidth - padding.horizontal;
        var cols = ((usable + gap) / (maxTile + gap)).ceil().clamp(2, 10);
        while (cols > 2 && (usable - gap * (cols - 1)) / cols < minTile) {
          cols--;
        }
        final tileW = (usable - gap * (cols - 1)) / cols;
        return GridView.builder(
          padding: padding,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: gap,
            mainAxisSpacing: 18,
            mainAxisExtent: tileW * 1.5 + 78,
          ),
          itemCount: books.length,
          itemBuilder: (context, i) => BookGridTile(
            book: books[i],
            selected: books[i].id == selectedId,
            badgeOnTop: badgeOnTop,
            onTap: () => onTap(books[i]),
          ),
        );
      },
    );
  }
}

class GridListToggle extends StatelessWidget {
  const GridListToggle({super.key, required this.vm});
  final LibraryViewModel vm;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, bool grid, String label) {
      final on = vm.gridView == grid;
      return Semantics(
        selected: on,
        child: IconButton(
          tooltip: label,
          onPressed: () => vm.toggleGrid(grid),
          style: IconButton.styleFrom(
            backgroundColor: on ? AppColors.sand : AppColors.card,
            foregroundColor: on ? AppColors.accent : AppColors.muted,
            shape: const RoundedRectangleBorder(),
            minimumSize: const Size(40, 38),
          ),
          icon: Icon(icon, size: 19),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(9),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        btn(Icons.grid_view_outlined, true, 'Cuadrícula'),
        btn(Icons.view_list_outlined, false, 'Lista'),
      ]),
    );
  }
}

class SortButton extends StatelessWidget {
  const SortButton({super.key, required this.vm, this.long = false});
  final LibraryViewModel vm;
  final bool long;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<SortMode>(
      tooltip: 'Ordenar',
      initialValue: vm.sort,
      onSelected: vm.setSort,
      itemBuilder: (context) => [
        for (final m in SortMode.values) PopupMenuItem(value: m, child: Text(m.label)),
      ],
      child: _OutlinePill(
        icon: Icons.sort,
        label: long ? 'Ordenar por: ${vm.sort.label}' : 'Ordenar',
      ),
    );
  }
}

class CollectionFilterButton extends StatelessWidget {
  const CollectionFilterButton({super.key, required this.vm});
  final LibraryViewModel vm;

  Future<void> _pick(BuildContext context) async {
    final counts = vm.collectionCounts;
    final picked = await showModalBottomSheet<_Pick>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.card,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Center(child: Text('Colecciones', style: AppTheme.serif(20))),
            const SizedBox(height: 8),
            ListTile(
              title: const Text('Todas'),
              trailing: Text('${vm.ownedBooks.length}'),
              selected: vm.selectedCollection == null,
              onTap: () => Navigator.pop(sheet, const _Pick(null)),
            ),
            for (final e in counts.entries)
              ListTile(
                title: Text(e.key),
                trailing: Text('${e.value}'),
                selected: vm.selectedCollection == e.key,
                onTap: () => Navigator.pop(sheet, _Pick(e.key)),
              ),
          ],
        ),
      ),
    );
    if (picked != null) vm.selectCollection(picked.name);
  }

  @override
  Widget build(BuildContext context) {
    final name = vm.selectedCollection ?? 'Todas';
    final count = vm.selectedCollection == null
        ? vm.ownedBooks.length
        : (vm.collectionCounts[vm.selectedCollection] ?? 0);
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () => _pick(context),
      child: _OutlinePill(label: '$name ($count)', trailing: Icons.expand_more),
    );
  }
}

class _Pick {
  const _Pick(this.name);
  final String? name;
}

class _OutlinePill extends StatelessWidget {
  const _OutlinePill({required this.label, this.icon, this.trailing});
  final String label;
  final IconData? icon;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 17), const SizedBox(width: 6)],
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        if (trailing != null) ...[const SizedBox(width: 4), Icon(trailing, size: 17)],
      ]),
    );
  }
}

class EmptyLibrary extends StatelessWidget {
  const EmptyLibrary({super.key, required this.hasBooks});
  final bool hasBooks;

  @override
  Widget build(BuildContext context) {
    final account = AppScope.of(context).account;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(hasBooks ? Icons.search_off : Icons.auto_stories_outlined,
                size: 52, color: AppColors.border),
            const SizedBox(height: 12),
            Text(
              hasBooks ? 'Ningún libro coincide con el filtro' : 'Tu biblioteca está vacía',
              style: AppTheme.serif(20),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              hasBooks
                  ? 'Prueba con otra búsqueda o cambia el filtro.'
                  : 'Agrega libros por título, ISBN o con la factura en PDF.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
            if (!hasBooks) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                style: AppTheme.filled(),
                onPressed: () => openAddBooks(context),
                icon: const Icon(Icons.add),
                label: const Text('Agregar libros'),
              ),
              if (account.available && !account.signedIn) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => openAccountScreen(context),
                  child: const Text('¿Ya tienes cuenta? Inicia sesión'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class CollectionsView extends StatelessWidget {
  const CollectionsView({super.key, required this.vm});
  final LibraryViewModel vm;

  Future<void> _new(BuildContext context) async {
    final name = await promptText(context, title: 'Nueva colección', label: 'Nombre');
    if (name != null) await vm.addCollection(name);
  }

  @override
  Widget build(BuildContext context) {
    final counts = vm.collectionCounts;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 96),
      children: [
        for (final e in counts.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: const Icon(Icons.folder_outlined, color: AppColors.accent),
                title: Text(e.key),
                trailing: Text('${e.value}', style: const TextStyle(color: AppColors.muted)),
                onTap: () => vm.selectCollection(e.key),
              ),
            ),
          ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          style: AppTheme.outlined(),
          onPressed: () => _new(context),
          icon: const Icon(Icons.create_new_folder_outlined),
          label: const Text('Nueva colección'),
        ),
      ],
    );
  }
}

class TagsView extends StatelessWidget {
  const TagsView({super.key, required this.vm});
  final LibraryViewModel vm;

  @override
  Widget build(BuildContext context) {
    final tags = vm.tagCounts;
    if (tags.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Aún no tienes etiquetas.\nAgrégalas al editar un libro (por ejemplo: "prestado", "favorito").',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final e in tags.entries)
            ActionChip(
              avatar: const Icon(Icons.sell_outlined, size: 18),
              backgroundColor: AppColors.card,
              side: const BorderSide(color: AppColors.line),
              label: Text('${e.key} · ${e.value}'),
              onPressed: () => vm.selectTag(e.key),
            ),
        ],
      ),
    );
  }
}

/// Círculo con la inicial del correo; muestra el estado de la sincronización.
class AccountAvatar extends StatelessWidget {
  const AccountAvatar({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) {
    final account = AppScope.of(context).account;
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) {
        final email = account.email;
        final initial = (email != null && email.isNotEmpty) ? email[0].toUpperCase() : null;
        final tip = !account.available
            ? 'Biblioteca local'
            : !account.signedIn
                ? 'Sin cuenta: toca para iniciar sesión'
                : switch (account.status) {
                    SyncStatus.syncing => 'Sincronizando…',
                    SyncStatus.error => account.error ?? 'Error al sincronizar',
                    SyncStatus.idle => describeLastSync(account.lastSync),
                  };
        final dot = account.status == SyncStatus.error
            ? const Color(0xFFC2583A)
            : account.signedIn
                ? const Color(0xFF5E8F55)
                : null;
        return Tooltip(
          message: tip,
          child: InkResponse(
            radius: size * .6,
            onTap: !account.available
                ? null
                : account.signedIn
                    ? account.sync
                    : () => openAccountScreen(context),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: size / 2,
                  backgroundColor: const Color(0xFFE8D9C8),
                  foregroundColor: const Color(0xFF7A4A30),
                  child: initial == null
                      ? Icon(Icons.person_outline, size: size * .5)
                      : Text(initial, style: AppTheme.serif(size * .45, color: const Color(0xFF7A4A30))),
                ),
                if (dot != null)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: size * .28,
                      height: size * .28,
                      decoration: BoxDecoration(
                        color: dot,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.cream, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
