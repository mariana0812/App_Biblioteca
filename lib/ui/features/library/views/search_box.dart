import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme.dart';
import '../view_models/library_view_model.dart';

/// Buscador de la biblioteca. Siempre muestra lo que de verdad se está
/// buscando (aunque la pantalla se vuelva a abrir) y tiene una X para
/// borrar la búsqueda y volver a ver todos los libros. Esc también borra.
class SearchBox extends StatefulWidget {
  const SearchBox({super.key, required this.vm, required this.hint});

  final LibraryViewModel vm;
  final String hint;

  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  late final _controller = TextEditingController(text: widget.vm.query);

  @override
  void initState() {
    super.initState();
    widget.vm.addListener(_sync);
  }

  @override
  void dispose() {
    widget.vm.removeListener(_sync);
    _controller.dispose();
    super.dispose();
  }

  /// Si la búsqueda se borra desde otro lado (menú, otra pantalla),
  /// el campo también se vacía.
  void _sync() {
    if (_controller.text != widget.vm.query) {
      _controller.value = TextEditingValue(
        text: widget.vm.query,
        selection: TextSelection.collapsed(offset: widget.vm.query.length),
      );
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final hasText = widget.vm.query.isNotEmpty;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.vm.clearQuery,
      },
      child: TextField(
        controller: _controller,
        onChanged: widget.vm.setQuery,
        decoration: AppTheme.searchField(widget.hint).copyWith(
          suffixIcon: hasText
              ? IconButton(
                  tooltip: 'Borrar búsqueda',
                  icon: const Icon(Icons.close, size: 18, color: AppColors.muted),
                  onPressed: widget.vm.clearQuery,
                )
              : null,
        ),
      ),
    );
  }
}
