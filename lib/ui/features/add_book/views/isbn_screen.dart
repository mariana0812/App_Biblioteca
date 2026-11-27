import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../data/services/book_api_service.dart';
import '../../../../domain/isbn.dart';
import '../../../../domain/models/book.dart';
import '../../../core/platform.dart';
import '../../book_edit/views/book_edit_screen.dart';
import 'barcode_scanner_screen.dart';

/// Agregar por ISBN. En escritorio funciona con un lector de código de
/// barras USB (escribe los dígitos y Enter); en el celular, con la cámara.
class IsbnScreen extends StatefulWidget {
  const IsbnScreen({super.key});

  @override
  State<IsbnScreen> createState() => _IsbnScreenState();
}

class _IsbnScreenState extends State<IsbnScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _loading = false;
  String? _message;
  bool _messageIsError = false;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _say(String text, {bool error = false}) => setState(() {
        _message = text;
        _messageIsError = error;
      });

  Future<void> _lookup(String input) async {
    final isbn = Isbn.normalize(input);
    if (isbn == null) {
      _say('Ese ISBN no es válido. Revisa los dígitos.', error: true);
      _focus.requestFocus();
      return;
    }

    final scope = AppScope.of(context);
    final owned = scope.library.byIsbn(isbn);
    setState(() {
      _loading = true;
      _message = null;
    });

    Book? found;
    try {
      found = await scope.lookup.findByIsbn(isbn);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);

    if (found == null) {
      _say(
        'No encontré datos en línea para $isbn. Complétalos a mano.',
        error: true,
      );
    }
    final draft = found ??
        Book(
          id: '',
          title: '',
          isbn13: isbn,
          isbn10: Isbn.to10(isbn),
          coverUrl: BookApiService.openLibraryCoverUrl(isbn),
          addedAt: DateTime.now(),
        );

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BookEditScreen(book: draft, isNew: true)),
    );
    if (!mounted) return;
    if (saved == true) {
      _controller.clear();
      _say(owned == null
          ? '✓ Guardado. Puedes pasar el siguiente.'
          : '✓ Actualizado. Puedes pasar el siguiente.');
    }
    _focus.requestFocus();
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
    if (code == null || !mounted) return;
    _controller.text = code;
    await _lookup(code);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Agregar por ISBN')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(Icons.qr_code_2, size: 72, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                isMobile
                    ? 'Escanea el código de barras de la contraportada o escribe el ISBN.'
                    : 'Escribe el ISBN (está en la contraportada, empieza por 978 o 979). '
                        'Si tienes un lector de código de barras USB, haz clic en el campo y escanea: '
                        'se busca solo.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _controller,
                focusNode: _focus,
                autofocus: !isMobile,
                enabled: !_loading,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.search,
                onSubmitted: _lookup,
                style: const TextStyle(fontSize: 22, letterSpacing: 1.5),
                decoration: InputDecoration(
                  labelText: 'ISBN',
                  border: const OutlineInputBorder(),
                  hintText: '978…',
                  suffixIcon: IconButton(
                    tooltip: 'Buscar',
                    icon: const Icon(Icons.search),
                    onPressed: _loading ? null : () => _lookup(_controller.text),
                  ),
                ),
              ),
              if (isMobile) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _loading ? null : _scan,
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Escanear con la cámara'),
                ),
              ],
              const SizedBox(height: 24),
              if (_loading) const Center(child: CircularProgressIndicator()),
              if (_message != null)
                Text(
                  _message!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: _messageIsError
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
