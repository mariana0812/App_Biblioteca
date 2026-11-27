import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../domain/models/book.dart';
import '../../../core/widgets/book_cover.dart';
import '../../book_edit/views/book_edit_screen.dart';
import '../view_models/search_view_model.dart';

class SearchTitleScreen extends StatefulWidget {
  const SearchTitleScreen({super.key});

  @override
  State<SearchTitleScreen> createState() => _SearchTitleScreenState();
}

class _SearchTitleScreenState extends State<SearchTitleScreen> {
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

  Future<void> _choose(Book book) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BookEditScreen(book: book, isNew: true)),
    );
    if (saved == true) {
      messenger.showSnackBar(
        SnackBar(content: Text('«${book.title}» quedó en tu biblioteca')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = _vm!;
    final library = AppScope.of(context).library;

    return Scaffold(
      appBar: AppBar(title: const Text('Buscar libro')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  onSubmitted: vm.search,
                  decoration: InputDecoration(
                    hintText: 'Título, autor o ambos',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Buscar',
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () => vm.search(_controller.text),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: vm,
                  builder: (context, _) {
                    if (vm.loading) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (vm.error != null) {
                      return Center(child: Text(vm.error!));
                    }
                    if (vm.results.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            vm.searched
                                ? 'No encontré resultados. Prueba con otras palabras o agrégalo a mano.'
                                : 'Escribe el título y presiona Enter.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                      itemCount: vm.results.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final book = vm.results[i];
                        final owned = book.isbn13 != null &&
                            library.byIsbn(book.isbn13!) != null;
                        final subtitle = [
                          if (book.authors.isNotEmpty) book.authorsLabel,
                          if (book.year != null) book.year!,
                          if (book.publisher != null) book.publisher!,
                        ].join(' · ');
                        return Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _choose(book),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Row(
                                children: [
                                  BookCover(
                                      book: book, width: 44, height: 66, radius: 4),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          book.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        if (subtitle.isNotEmpty)
                                          Text(
                                            subtitle,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                color: Colors.black54),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  owned
                                      ? const Chip(label: Text('Ya lo tienes'))
                                      : const Icon(Icons.add_circle_outline),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
