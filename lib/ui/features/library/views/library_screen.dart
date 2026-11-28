import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../domain/models/book.dart';
import '../../../core/widgets/dialogs.dart';
import '../../account/views/account_widgets.dart';
import '../../add_book/views/add_book_sheet.dart';
import '../../book_detail/views/book_detail_screen.dart';
import '../view_models/library_view_model.dart';
import 'book_actions.dart';
import 'book_tiles.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _search = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch(LibraryViewModel vm) {
    setState(() {
      _searching = !_searching;
      if (!_searching) {
        _search.clear();
        vm.setQuery('');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).library;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: _searching
              ? TextField(
                  controller: _search,
                  autofocus: true,
                  cursorColor: onPrimary,
                  style: TextStyle(color: onPrimary),
                  decoration: InputDecoration(
                    hintText: 'Buscar título, autor, ISBN…',
                    hintStyle: TextStyle(color: onPrimary.withValues(alpha: 0.7)),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  onChanged: vm.setQuery,
                )
              : const Text('Biblioteca'),
          actions: [
            const SyncStatusButton(),
            IconButton(
              tooltip: _searching ? 'Cerrar búsqueda' : 'Buscar',
              icon: Icon(_searching ? Icons.close : Icons.search),
              onPressed: () => _toggleSearch(vm),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          tooltip: 'Agregar libros',
          onPressed: () => showAddBookSheet(context),
          child: const Icon(Icons.add),
        ),
        body: vm.loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<LibraryView>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: LibraryView.collections,
                            label: Text('Colecciones'),
                          ),
                          ButtonSegment(
                            value: LibraryView.books,
                            label: Text('Libros'),
                          ),
                          ButtonSegment(
                            value: LibraryView.tags,
                            label: Text('Etiquetas'),
                          ),
                        ],
                        selected: {vm.view},
                        onSelectionChanged: (s) => vm.setView(s.first),
                      ),
                    ),
                  ),
                  Expanded(
                    child: switch (vm.view) {
                      LibraryView.collections => _CollectionsView(vm: vm),
                      LibraryView.books => _BooksView(vm: vm),
                      LibraryView.tags => _TagsView(vm: vm),
                    },
                  ),
                ],
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Libros

class _BooksView extends StatelessWidget {
  const _BooksView({required this.vm});

  final LibraryViewModel vm;

  void _open(BuildContext context, Book book) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => BookDetailScreen(bookId: book.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final books = vm.visibleBooks;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Expanded(child: _CollectionFilterButton(vm: vm)),
              const SizedBox(width: 8),
              PopupMenuButton<SortMode>(
                tooltip: 'Ordenar',
                initialValue: vm.sort,
                onSelected: vm.setSort,
                itemBuilder: (context) => [
                  for (final m in SortMode.values)
                    PopupMenuItem(value: m, child: Text(m.label)),
                ],
                child: Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: const Icon(Icons.sort),
                ),
              ),
            ],
          ),
        ),
        if (vm.selectedTag != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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
              ? _EmptyState(hasBooks: vm.allBooks.isNotEmpty)
              : LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 700) {
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 190,
                          childAspectRatio: 0.52,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: books.length,
                        itemBuilder: (context, i) {
                          final book = books[i];
                          return BookGridTile(
                            book: book,
                            onTap: () => _open(context, book),
                            onBookmark: () => vm.toggleBookmark(book),
                          );
                        },
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: books.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final book = books[i];
                        return BookListTile(
                          book: book,
                          onTap: () => _open(context, book),
                          onBookmark: () => vm.toggleBookmark(book),
                          onAction: (a) => handleBookAction(context, book, a),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Botón "Varios  6 ▾" que abre la hoja de colecciones (como en tu captura).
class _CollectionFilterButton extends StatelessWidget {
  const _CollectionFilterButton({required this.vm});

  final LibraryViewModel vm;

  Future<void> _pick(BuildContext context) async {
    final counts = vm.collectionCounts;
    final picked = await showModalBottomSheet<_Pick>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'Colecciones',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
            ),
            ListTile(
              title: const Text('Todas'),
              trailing: Text('${vm.allBooks.length}'),
              selected: vm.selectedCollection == null,
              onTap: () => Navigator.pop(sheetContext, const _Pick(null)),
            ),
            for (final entry in counts.entries)
              ListTile(
                title: Text(entry.key),
                trailing: Text('${entry.value}'),
                selected: vm.selectedCollection == entry.key,
                onTap: () => Navigator.pop(sheetContext, _Pick(entry.key)),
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
        ? vm.allBooks.length
        : (vm.collectionCounts[vm.selectedCollection] ?? 0);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _pick(context),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.black12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
              Text('$count', style: const TextStyle(color: Colors.black54)),
              const Icon(Icons.arrow_drop_down, color: Colors.black54),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pick {
  const _Pick(this.name);
  final String? name;
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasBooks});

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
            Icon(
              hasBooks ? Icons.search_off : Icons.auto_stories_outlined,
              size: 56,
              color: Colors.black38,
            ),
            const SizedBox(height: 12),
            Text(
              hasBooks
                  ? 'Ningún libro coincide con el filtro.'
                  : 'Tu biblioteca está vacía.\nToca + para agregar libros por título, ISBN o con una factura en PDF.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54, fontSize: 15),
            ),
            if (!hasBooks && account.available && !account.signedIn) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => openAccountScreen(context),
                icon: const Icon(Icons.login),
                label: const Text('¿Ya tienes cuenta? Inicia sesión'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------- Colecciones

class _CollectionsView extends StatelessWidget {
  const _CollectionsView({required this.vm});

  final LibraryViewModel vm;

  Future<void> _newCollection(BuildContext context) async {
    final name = await promptText(
      context,
      title: 'Nueva colección',
      label: 'Nombre',
    );
    if (name != null) await vm.addCollection(name);
  }

  @override
  Widget build(BuildContext context) {
    final counts = vm.collectionCounts;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: [
        for (final entry in counts.entries)
          Card(
            elevation: 0,
            color: Colors.white,
            child: ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(entry.key),
              trailing: Text(
                '${entry.value}',
                style: const TextStyle(fontSize: 16, color: Colors.black54),
              ),
              onTap: () => vm.selectCollection(entry.key),
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _newCollection(context),
          icon: const Icon(Icons.create_new_folder_outlined),
          label: const Text('Nueva colección'),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------- Etiquetas

class _TagsView extends StatelessWidget {
  const _TagsView({required this.vm});

  final LibraryViewModel vm;

  @override
  Widget build(BuildContext context) {
    final tags = vm.tagCounts;
    if (tags.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Aún no tienes etiquetas.\nAgrégalas al editar un libro (por ejemplo: "pendiente", "prestado", "favorito").',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 15),
          ),
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final entry in tags.entries)
            ActionChip(
              avatar: const Icon(Icons.sell_outlined, size: 18),
              label: Text('${entry.key} · ${entry.value}'),
              onPressed: () => vm.selectTag(entry.key),
            ),
        ],
      ),
    );
  }
}
