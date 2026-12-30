import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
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
    final file = await FilePicker.pickFile(
      dialogTitle: 'Elige la factura en PDF',
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (file == null || !mounted) return;
    await _vm!.loadFile(file);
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
        final canImport = !vm.parsing && !vm.importing && !vm.enriching && vm.selectedCount > 0;
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 72,
            titleSpacing: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Importar factura'),
                Text(
                  vm.enriching ? 'Buscando cada libro…' : 'Revisa los libros y agrégalos',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: AppColors.muted),
                ),
              ],
            ),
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
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      border: Border(top: BorderSide(color: AppColors.line)),
                    ),
                    child: FilledButton(
                      style: AppTheme.filled().copyWith(
                        minimumSize: const WidgetStatePropertyAll(Size.fromHeight(52)),
                      ),
                      onPressed: canImport ? _import : null,
                      child: vm.enriching
                          ? Text('Buscando datos… (${vm.lookedUp}/${vm.items.length})')
                          : vm.importing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Row(children: [
                                  Expanded(
                                    child: Text('Agregar ${vm.selectedCount} '
                                        '${vm.selectedCount == 1 ? 'libro' : 'libros'}'),
                                  ),
                                  if (vm.selectedTotal > 0) Text(formatMoney(vm.selectedTotal)),
                                ]),
                    ),
                  ),
                ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: _body(vm, library.collections),
            ),
          ),
        );
      },
    );
  }

  Widget _body(InvoiceImportViewModel vm, List<String> collections) {
    if (vm.parsing) return const Center(child: CircularProgressIndicator());
    if (vm.fileName == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.receipt_long_outlined, size: 56, color: AppColors.border),
              const SizedBox(height: 12),
              Text('Elige la factura de tu compra', style: AppTheme.serif(20)),
              const SizedBox(height: 6),
              Text('Leo los ISBN del PDF y busco los datos de cada libro.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: AppTheme.filled(),
                onPressed: _pickFile,
                icon: const Icon(Icons.upload_file),
                label: const Text('Elegir PDF'),
              ),
            ],
          ),
        ),
      );
    }

    final invoice = vm.invoice;
    final owned = vm.items.where((i) => i.owned != null).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Icon(Icons.description_outlined, color: AppColors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(vm.fileName!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  Text(
                    [
                      if (invoice?.store != null) invoice!.store!,
                      if (invoice?.number != null) invoice!.number!,
                      if (invoice?.date != null) formatDate(invoice!.date!),
                      '${vm.items.length} libros encontrados',
                      if (owned > 0) '$owned ya los tienes',
                    ].join(' · '),
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            if (vm.items.isNotEmpty && !vm.enriching)
              const Icon(Icons.check_circle, color: Color(0xFF4F7F47)),
          ]),
        ),
        if (vm.enriching) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: vm.items.isEmpty ? null : vm.lookedUp / vm.items.length,
              minHeight: 6,
              color: AppColors.accent,
              backgroundColor: AppColors.trackDeep,
            ),
          ),
        ],
        if (vm.error != null) ...[
          const SizedBox(height: 10),
          Text(vm.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        if (vm.items.isNotEmpty) ...[
          const SizedBox(height: 14),
          CollectionField(
            controller: _collection,
            collections: collections,
            onChanged: vm.setCollection,
          ),
          const SizedBox(height: 16),
          Text('Datos encontrados (${vm.items.length} libros)',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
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
    final (String status, Color color) = switch (item.status) {
      _ when item.owned != null => ('Ya lo tienes · márcalo para sumar una copia', AppColors.warn),
      _ when vm.library.wishFor(book) != null =>
        ('Está en tu lista de deseos · pasará a tu biblioteca', AppColors.ok),
      LookupStatus.pending => ('Buscando datos…', AppColors.muted),
      LookupStatus.found => ('Datos encontrados', AppColors.ok),
      LookupStatus.notFound => ('Sin datos en línea · se usa el título de la factura', AppColors.muted),
    };
    return InkWell(
      onTap: () => vm.toggle(item, !item.selected),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
        child: Row(children: [
          BookCover(book: book, width: 42, height: 63, radius: 3, shadow: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                if (book.authors.isNotEmpty)
                  Text(book.authorsLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: AppColors.inkSoft)),
                Text(
                  [
                    'ISBN ${item.source.isbn13}',
                    if (item.source.quantity > 1) '${item.source.quantity} copias',
                  ].join(' · '),
                  style: TextStyle(fontSize: 11, color: AppColors.muted),
                ),
                if (item.source.unitPrice != null)
                  Text(formatMoney(item.source.unitPrice!),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                Text(status, style: TextStyle(fontSize: 11.5, color: color)),
              ],
            ),
          ),
          Checkbox(
            value: item.selected,
            activeColor: AppColors.accent,
            onChanged: (v) => vm.toggle(item, v ?? false),
          ),
        ]),
      ),
    );
  }
}
