import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../domain/isbn.dart';
import '../../../../domain/models/book.dart';
import '../../../../domain/text_utils.dart';
import '../../../core/format.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/cover_picker.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/collection_field.dart';
import '../../../core/widgets/status_widgets.dart';

/// Formulario para revisar un libro antes de agregarlo, o para editarlo.
/// Devuelve `true` al cerrar si se guardó.
class BookEditScreen extends StatefulWidget {
  const BookEditScreen({super.key, required this.book, this.isNew = false});

  final Book book;
  final bool isNew;

  @override
  State<BookEditScreen> createState() => _BookEditScreenState();
}

class _BookEditScreenState extends State<BookEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Book _b = widget.book;

  late final _title = TextEditingController(text: _b.title);
  late final _authors = TextEditingController(text: _b.authors.join(', '));
  late final _isbn13 = TextEditingController(text: _b.isbn13 ?? '');
  late final _isbn10 = TextEditingController(text: _b.isbn10 ?? '');
  late final _publisher = TextEditingController(text: _b.publisher ?? '');
  late final _published = TextEditingController(text: _b.publishedDate ?? '');
  late final _pages = TextEditingController(text: _b.pageCount?.toString() ?? '');
  late final _collection = TextEditingController(text: _b.collection);
  late final _tags = TextEditingController(text: _b.tags.join(', '));
  late final _copies = TextEditingController(text: '${_b.copies}');
  late final _description = TextEditingController(text: _b.description ?? '');
  late final _cover = TextEditingController(text: _b.coverUrl ?? '');
  late final _notes = TextEditingController(text: _b.notes ?? '');
  late final _store = TextEditingController(text: _b.purchase?.store ?? '');
  late final _invoice = TextEditingController(text: _b.purchase?.invoiceNumber ?? '');
  late final _purchaseDate = TextEditingController(
    text: _b.purchase?.date == null ? '' : formatDate(_b.purchase!.date!),
  );
  late final _price = TextEditingController(
    text: _b.purchase?.price == null ? '' : _b.purchase!.price!.round().toString(),
  );

  bool _saving = false;
  bool _completing = false;
  late ReadingStatus _status = _b.status;
  late double _progress = _b.progress.toDouble();
  late int? _rating = _b.rating;

  List<TextEditingController> get _all => [
        _title, _authors, _isbn13, _isbn10, _publisher, _published, _pages,
        _collection, _tags, _copies, _description, _cover, _notes, _store,
        _invoice, _purchaseDate, _price,
      ];

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  String? _nullIfEmpty(String s) => s.trim().isEmpty ? null : s.trim();

  Book _buildBook() {
    final isbn13 = Isbn.normalize(_isbn13.text);
    final isbn10Raw = Isbn.clean(_isbn10.text);
    final purchase = Purchase(
      store: _nullIfEmpty(_store.text),
      invoiceNumber: _nullIfEmpty(_invoice.text),
      date: parseDate(_purchaseDate.text),
      price: parseMoney(_price.text),
    );
    return Book(
      id: _b.id,
      title: _title.text.trim(),
      authors: splitList(_authors.text),
      isbn13: isbn13,
      isbn10: isbn10Raw.isNotEmpty
          ? isbn10Raw
          : (isbn13 == null ? null : Isbn.to10(isbn13)),
      publisher: _nullIfEmpty(_publisher.text),
      publishedDate: _nullIfEmpty(_published.text),
      pageCount: int.tryParse(_pages.text.trim()),
      description: _nullIfEmpty(_description.text),
      coverUrl: _nullIfEmpty(_cover.text),
      language: _b.language,
      collection: _nullIfEmpty(_collection.text) ?? Book.defaultCollection,
      tags: splitList(_tags.text),
      copies: int.tryParse(_copies.text.trim()) ?? 1,
      addedAt: _b.addedAt,
      bookmarked: _b.bookmarked,
      status: _status,
      progress: _status == ReadingStatus.read
          ? 100
          : _status == ReadingStatus.reading
              ? _progress.round()
              : 0,
      finishedAt: _status == ReadingStatus.read
          ? (_b.status == ReadingStatus.read ? _b.finishedAt : DateTime.now())
          : null,
      purchase: purchase.isEmpty ? null : purchase,
      notes: _nullIfEmpty(_notes.text),
      rating: _rating,
    );
  }

  Future<void> _changeCover() async {
    final url = await pickCover(context);
    if (url != null && mounted) setState(() => _cover.text = url);
  }

  /// Completa los campos vacíos con lo que encuentre en línea.
  Future<void> _completeMissing() async {
    final lookup = AppScope.of(context).lookup;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _completing = true);
    final filled = <String>[];
    try {
      final before = _buildBook();
      final after = await lookup.completeMissing(before);
      void put(TextEditingController c, String? value, String label) {
        if (c.text.trim().isEmpty && value != null && value.trim().isNotEmpty) {
          c.text = value;
          filled.add(label);
        }
      }
      put(_authors, after.authors.join(', '), 'autor');
      put(_publisher, after.publisher, 'editorial');
      put(_published, after.publishedDate, 'año');
      put(_pages, after.pageCount?.toString(), 'páginas');
      put(_description, after.description, 'descripción');
      put(_isbn10, after.isbn10, 'ISBN 10');
      if (after.coverUrl != before.coverUrl && after.coverUrl != null) {
        _cover.text = after.coverUrl!;
        filled.add('portada');
      }
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('No pude conectarme para buscar datos.')));
    }
    if (!mounted) return;
    setState(() => _completing = false);
    messenger.showSnackBar(SnackBar(
      content: Text(filled.isEmpty
          ? 'No encontré datos nuevos. Puedes buscarlo en Buscalibre y pegarlos.'
          : 'Completé: ${filled.join(', ')}.'),
    ));
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final library = AppScope.of(context).library;
    final book = _buildBook();
    setState(() => _saving = true);

    try {
      if (!widget.isNew) {
        await library.update(book);
      } else {
        // Si lo que ya existe es un deseo y este libro sí lo tienes, no es un
        // repetido: addBought lo pasa de la lista de deseos a la biblioteca.
        final existing = library.ownedByIsbn(book.isbn13) ??
            (book.owned || book.isbn13 == null ? null : library.byIsbn(book.isbn13!));
        if (existing != null) {
          final choice = await _askDuplicate(existing, canAddCopy: book.owned);
          if (!mounted || choice == null) return;
          if (choice == _DuplicateChoice.addCopy) {
            await library.addCopies(existing, book.copies);
          } else {
            await library.addBought(book);
          }
        } else {
          await library.addBought(book);
        }
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<_DuplicateChoice?> _askDuplicate(Book existing, {required bool canAddCopy}) =>
      showDialog<_DuplicateChoice>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(existing.owned ? 'Ya tienes este libro' : 'Ya está en tus deseos'),
          content: Text(
            existing.owned
                ? '«${existing.title}» ya está en tu biblioteca '
                    '(${existing.copies} ${existing.copies == 1 ? 'copia' : 'copias'}).'
                : '«${existing.title}» ya está en tu lista de deseos.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, _DuplicateChoice.separate),
              child: const Text('Guardar aparte'),
            ),
            if (canAddCopy)
              FilledButton(
                onPressed: () => Navigator.pop(context, _DuplicateChoice.addCopy),
                child: const Text('Sumar una copia'),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context).library;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? 'Agregar libro' : 'Editar libro'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              style: AppTheme.filled().copyWith(
                minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
              ),
              onPressed: _saving ? null : _save,
              child: const Text('Guardar'),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(children: [
                      ListenableBuilder(
                        listenable: _cover,
                        builder: (context, _) => BookCover(
                          book: widget.book.copyWith(
                            title: _title.text,
                            coverUrl: _cover.text.trim(),
                          ),
                          width: 96,
                          height: 144,
                          radius: 4,
                          shadow: true,
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: AppColors.accentText),
                        onPressed: _changeCover,
                        child: const Text('Cambiar portada'),
                      ),
                    ]),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        children: [
                          _field(
                            _title,
                            'Título',
                            maxLines: 2,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Escribe el título'
                                : null,
                          ),
                          _field(
                            _authors,
                            'Autores',
                            helper: 'Sepáralos con comas',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(
                    style: AppTheme.outlined(),
                    onPressed: _completing ? null : _completeMissing,
                    icon: _completing
                        ? const SizedBox(
                            width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.auto_fix_high, size: 18),
                    label: const Text('Buscar datos que faltan'),
                  ),
                  OutlinedButton.icon(
                    style: AppTheme.outlined(),
                    onPressed: () => openInBuscalibre(context, _buildBook()),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Ver en Buscalibre'),
                  ),
                ]),
                _section('Datos del libro'),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        _isbn13,
                        'ISBN 13',
                        keyboard: TextInputType.number,
                        validator: (v) => (v == null ||
                                v.trim().isEmpty ||
                                Isbn.normalize(v) != null)
                            ? null
                            : 'ISBN no válido',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_isbn10, 'ISBN 10')),
                  ],
                ),
                _field(_publisher, 'Editorial'),
                Row(
                  children: [
                    Expanded(child: _field(_published, 'Publicado (año)')),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        _pages,
                        'Páginas',
                        keyboard: TextInputType.number,
                        validator: (v) => (v == null ||
                                v.trim().isEmpty ||
                                int.tryParse(v.trim()) != null)
                            ? null
                            : 'Solo números',
                      ),
                    ),
                  ],
                ),
                _field(_description, 'Descripción', maxLines: 6),
                _field(_cover, 'URL de la portada', keyboard: TextInputType.url),
                _section('Lectura'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in ReadingStatus.values)
                      ChoiceChip(
                        label: Text(s.label),
                        selected: _status == s,
                        showCheckmark: false,
                        selectedColor: StatusStyle.of(s).bg,
                        backgroundColor: AppColors.card,
                        side: BorderSide(color: AppColors.line),
                        labelStyle: TextStyle(
                          color: _status == s ? StatusStyle.of(s).fg : AppColors.inkSoft,
                          fontWeight: _status == s ? FontWeight.w600 : FontWeight.w400,
                        ),
                        onSelected: (_) => setState(() => _status = s),
                      ),
                  ],
                ),
                if (_status == ReadingStatus.reading)
                  Row(children: [
                    Expanded(
                      child: Slider(
                        value: _progress,
                        max: 100,
                        divisions: 20,
                        activeColor: AppColors.accent,
                        label: '${_progress.round()} %',
                        onChanged: (v) => setState(() => _progress = v),
                      ),
                    ),
                    SizedBox(width: 48, child: Text('${_progress.round()} %')),
                  ]),
                if (_status == ReadingStatus.read)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(children: [
                      Text('Tu calificación', style: TextStyle(color: AppColors.inkSoft)),
                      const SizedBox(width: 12),
                      StarRating(rating: _rating, size: 28, onChanged: (v) => setState(() => _rating = v)),
                    ]),
                  ),
                const SizedBox(height: 8),
                _section('Tu ejemplar'),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: CollectionField(
                    controller: _collection,
                    collections: library.collections,
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: _field(
                        _tags,
                        'Etiquetas',
                        helper: 'Ej.: pendiente, prestado',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        _copies,
                        'Copias',
                        keyboard: TextInputType.number,
                        validator: (v) => (int.tryParse(v?.trim() ?? '') ?? 0) >= 1
                            ? null
                            : 'Mínimo 1',
                      ),
                    ),
                  ],
                ),
                _field(_notes, 'Notas', maxLines: 3),
                _section('Compra'),
                Row(
                  children: [
                    Expanded(child: _field(_store, 'Tienda')),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_invoice, 'N.º de factura')),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        _purchaseDate,
                        'Fecha (dd/mm/aaaa)',
                        keyboard: TextInputType.datetime,
                        validator: (v) => (v == null ||
                                v.trim().isEmpty ||
                                parseDate(v) != null)
                            ? null
                            : 'Usa dd/mm/aaaa',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        _price,
                        'Precio pagado',
                        keyboard: TextInputType.number,
                        validator: (v) => (v == null ||
                                v.trim().isEmpty ||
                                parseMoney(v) != null)
                            ? null
                            : 'Solo números',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  style: AppTheme.filled(),
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.check),
                  label: Text(widget.isNew ? 'Agregar a mi biblioteca' : 'Guardar cambios'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
        child: Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      );

  Widget _field(
    TextEditingController controller,
    String label, {
    String? helper,
    int maxLines = 1,
    TextInputType? keyboard,
    FormFieldValidator<String>? validator,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: controller,
          maxLines: maxLines,
          minLines: 1,
          keyboardType: maxLines > 1 ? TextInputType.multiline : keyboard,
          validator: validator,
          decoration: AppTheme.field(label, helper: helper),
        ),
      );
}

enum _DuplicateChoice { addCopy, separate }
