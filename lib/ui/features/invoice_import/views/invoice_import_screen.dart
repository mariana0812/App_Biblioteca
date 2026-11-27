import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../core/format.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/widgets/collection_field.dart';
import '../view_models/invoice_import_view_model.dart';

/// Importa los libros de una factura en PDF (p. ej. Buscalibre).
class InvoiceImportScreen extends StatefulWidget {
  const InvoiceImportScreen({super.key});

  @override
  State<InvoiceImportScreen> createState() => _InvoiceImportScreenState();
}

class _InvoiceImportScreenState extends State<InvoiceImportScreen> {
  InvoiceImportViewModel? _vm;
  late final _collection = TextEditingController(text: 'Varios');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_vm == null) {
      final scope = AppScope.of(context);
      _vm = InvoiceImportViewModel(
        library: scope.library,
        lookup: scope.lookup,
        invoices: scope.invoices,
      );
      _collection.text = _vm!.collection;
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickFile());
    }
  }

  @override
  void dispose() {
    _vm?.dispose();
    _collection.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Elige la factura en PDF',
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    final file = result?.files.single;
    if (file == null || file.path == null || !mounted) return;
    await _vm!.loadFile(file.path!, file.name);
  }

  Future<void> _import() async {
    final vm = _vm!;
    vm.setCollection(_collection.text);
    final count = await vm.importSelected();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Listo: $count ${count == 1 ? 'libro' : 'libros'} en tu biblioteca')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final vm = _vm!;
    final library = AppScope.of(context).library;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final canImport = !vm.parsing &&
            !vm.importing &&
            !vm.enriching &&
            vm.selectedCount > 0;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Importar factura'),
            actions: [
              IconButton(
                tooltip: 'Elegir otro PDF',
                icon: const Icon(Icons.upload_file),
                onPressed: vm.parsing || vm.importing ? null : _pickFile,
              ),
            ],
          ),
          bottomNavigationBar: vm.items.isEmpty
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: canImport ? _import : null,
                      icon: vm.importing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.library_add),
                      label: Text(
                        vm.enriching
                            ? 'Buscando datos… (${vm.lookedUp}/${vm.items.length})'
                            : 'Agregar ${vm.selectedCount} '
                                '${vm.selectedCount == 1 ? 'libro' : 'libros'}',
                      ),
                    ),
                  ),
                ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: _body(vm, library.collections),
            ),
          ),
        );
      },
    );
  }

  Widget _body(InvoiceImportViewModel vm, List<String> collections) {
    if (vm.parsing) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.fileName == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_long, size: 64, color: Colors.black38),
            const SizedBox(height: 12),
            const Text('Elige el PDF de la factura de compra.'),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _pickFile,
              icon: const Icon(Icons.upload_file),
              label: const Text('Elegir PDF'),
            ),
          ],
        ),
      );
    }

    final invoice = vm.invoice;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Card(
          elevation: 0,
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vm.fileName!,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  [
                    if (invoice?.store != null) invoice!.store!,
                    if (invoice?.number != null) 'Factura ${invoice!.number}',
                    if (invoice?.date != null) formatDate(invoice!.date!),
                    '${vm.items.length} libros encontrados',
                  ].join('  ·  '),
                  style: const TextStyle(color: Colors.black54),
                ),
                if (vm.error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    vm.error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (vm.items.isNotEmpty) ...[
          const SizedBox(height: 12),
          CollectionField(
            controller: _collection,
            collections: collections,
            onChanged: vm.setCollection,
          ),
          const SizedBox(height: 12),
          for (final item in vm.items) _ItemTile(vm: vm, item: item),
        ],
      ],
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.vm, required this.item});

  final InvoiceImportViewModel vm;
  final ImportItem item;

  @override
  Widget build(BuildContext context) {
    final book = vm.draftFor(item);
    final theme = Theme.of(context);

    final (String statusText, Color statusColor) = switch (item.status) {
      _ when item.owned != null => (
          'Ya lo tienes · márcalo para sumar una copia',
          Colors.orange.shade800,
        ),
      LookupStatus.pending => ('Buscando datos…', Colors.black45),
      LookupStatus.found => ('Datos encontrados', Colors.green.shade700),
      LookupStatus.notFound => (
          'Sin datos en línea · se usará el título de la factura',
          Colors.black54,
        ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => vm.toggle(item, !item.selected),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 12, 10),
            child: Row(
              children: [
                Checkbox(
                  value: item.selected,
                  onChanged: (v) => vm.toggle(item, v ?? false),
                ),
                BookCover(book: book, width: 44, height: 66, radius: 4),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (book.authors.isNotEmpty)
                        Text(
                          book.authorsLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      Text(
                        [
                          'ISBN ${item.source.isbn13}',
                          if (item.source.quantity > 1) '${item.source.quantity} copias',
                          if (item.source.unitPrice != null)
                            formatMoney(item.source.unitPrice!),
                        ].join(' · '),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: Colors.black54),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          if (item.status == LookupStatus.pending)
                            const Padding(
                              padding: EdgeInsets.only(right: 6),
                              child: SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                          Flexible(
                            child: Text(
                              statusText,
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: statusColor),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
