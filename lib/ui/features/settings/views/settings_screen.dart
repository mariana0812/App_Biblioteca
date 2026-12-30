import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../domain/models/book.dart';
import '../../../../domain/use_cases/store_stats.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../view_models/appearance_view_model.dart';
import '../../account/views/account_widgets.dart';
import '../../library/views/reading_progress_card.dart';
import 'stats_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _export(BuildContext context) async {
    final library = AppScope.of(context).library;
    final messenger = ScaffoldMessenger.of(context);
    final bytes = Uint8List.fromList(utf8.encode(library.exportJson()));
    try {
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Guardar respaldo',
        fileName: 'biblioteca-${formatIsoDate(DateTime.now())}.json',
        mimeType: 'application/json',
        bytes: bytes,
      );
      if (saved == null) return;
      messenger.showSnackBar(const SnackBar(content: Text('Respaldo guardado')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('No se pudo guardar: $e')));
    }
  }

  Future<void> _import(BuildContext context) async {
    final library = AppScope.of(context).library;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Elige un respaldo (.json)',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (file == null) return;
      final added =
          await library.importJson(utf8.decode(await file.readAsBytes()));
      messenger.showSnackBar(
        SnackBar(content: Text('Se agregaron $added libros del respaldo')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('No se pudo importar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context).library;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: library,
          builder: (context, _) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                children: [
                  Text('Configuración', style: AppTheme.serif(30)),
                  const SizedBox(height: 18),
                  const AccountCard(),
                  const SizedBox(height: 12),
                  ReadingProgressCard(vm: library),
                  const SizedBox(height: 12),
                  Row(children: [
                    _Stat('${library.ownedBooks.length}', 'títulos'),
                    const SizedBox(width: 8),
                    _Stat('${library.countFor(ReadingStatus.pending)}', 'pendientes'),
                    const SizedBox(width: 8),
                    _Stat('${library.collections.length}', 'colecciones'),
                  ]),
                  const SizedBox(height: 12),
                  _StoresCard(stores: library.stores.where((s) => s.books > 0).toList()),
                  const SizedBox(height: 12),
                  const _AppearanceCard(),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      border: Border.all(color: AppColors.line),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(children: [
                      _Row(
                        icon: Icons.download_outlined,
                        title: 'Exportar respaldo',
                        subtitle: 'Toda tu biblioteca en un archivo .json',
                        onTap: () => _export(context),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      _Row(
                        icon: Icons.upload_outlined,
                        title: 'Importar respaldo',
                        subtitle: 'Agrega libros de un .json sin borrar nada',
                        onTap: () => _import(context),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      _Row(
                        icon: Icons.auto_fix_high,
                        title: 'Completar datos que faltan',
                        subtitle: 'Busca descripción, páginas, autor y portada de los libros incompletos',
                        onTap: () => showDialog<void>(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => const _CompleteAllDialog(),
                        ),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      _Row(
                        icon: Icons.bar_chart,
                        title: 'Estadísticas y compras',
                        subtitle: 'Cuánto has comprado y leído, y libros por tienda',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const StatsScreen()),
                        ),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      FutureBuilder<String>(
                        future: library.dataFilePath(),
                        builder: (context, snap) => _Row(
                          icon: Icons.folder_outlined,
                          title: 'Dónde se guardan tus datos',
                          subtitleWidget: SelectableText(snap.data ?? '…',
                              style: TextStyle(fontSize: 12, color: AppColors.muted)),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  Text('Los datos de los libros vienen de Google Books y Open Library.',
                      style: TextStyle(fontSize: 13, color: AppColors.muted)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cuántos libros tienes de cada tienda.
class _StoresCard extends StatelessWidget {
  const _StoresCard({required this.stores});
  final List<StoreStat> stores;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.storefront_outlined, color: AppColors.accent),
              const SizedBox(width: 12),
              const Text('Libros por tienda', style: TextStyle(fontSize: 15)),
            ]),
            const SizedBox(height: 6),
            if (stores.isEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 36),
                child: Text('Aquí verás cuántos libros tienes de cada tienda.',
                    style: TextStyle(fontSize: 12, color: AppColors.muted)),
              ),
            for (final s in stores)
              Padding(
                padding: const EdgeInsets.only(left: 36, top: 6),
                child: Row(children: [
                  Expanded(
                    child: Text(s.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, color: AppColors.inkSoft)),
                  ),
                  const SizedBox(width: 12),
                  Text(s.booksLabel,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                ]),
              ),
          ],
        ),
      );
}

/// Modo claro, oscuro o automático (como el sistema).
class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard();

  static const _icons = {
    AppearanceMode.system: Icons.brightness_auto_outlined,
    AppearanceMode.light: Icons.light_mode_outlined,
    AppearanceMode.dark: Icons.dark_mode_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final appearance = AppScope.of(context).appearance;
    return ListenableBuilder(
      listenable: appearance,
      builder: (context, _) => Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.palette_outlined, color: AppColors.accent),
              const SizedBox(width: 12),
              const Text('Apariencia', style: TextStyle(fontSize: 15)),
            ]),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 36),
              child: Text(
                appearance.mode == AppearanceMode.system
                    ? 'Automático usa el modo de tu computador o celular'
                    : 'Modo ${appearance.mode.label.toLowerCase()}',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<AppearanceMode>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: AppColors.accentSoft,
                  selectedForegroundColor: AppColors.accentDeep,
                  foregroundColor: AppColors.inkSoft,
                  side: BorderSide(color: AppColors.border),
                ),
                segments: [
                  for (final m in AppearanceMode.values)
                    ButtonSegment(value: m, icon: Icon(_icons[m], size: 18), label: Text(m.label)),
                ],
                selected: {appearance.mode},
                onSelectionChanged: (set) => appearance.setMode(set.first),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.card,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: [
            Text(value, style: AppTheme.serif(24)),
            Text(label, style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ]),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: AppColors.accent),
        title: Text(title, style: const TextStyle(fontSize: 15)),
        subtitle: subtitleWidget ??
            (subtitle == null
                ? null
                : Text(subtitle!, style: TextStyle(fontSize: 12, color: AppColors.muted))),
        onTap: onTap,
      );
}

/// Recorre los libros incompletos y les busca los datos que faltan.
class _CompleteAllDialog extends StatefulWidget {
  const _CompleteAllDialog();

  @override
  State<_CompleteAllDialog> createState() => _CompleteAllDialogState();
}

class _CompleteAllDialogState extends State<_CompleteAllDialog> {
  int _done = 0;
  int _total = 0;
  int _improved = 0;
  bool _running = true;
  bool _cancel = false;

  static bool _incomplete(Book b) =>
      b.description == null ||
      b.pageCount == null ||
      b.authors.isEmpty ||
      b.coverUrl == null ||
      b.coverUrl!.contains('covers.openlibrary.org');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    final scope = AppScope.of(context);
    final todo = scope.library.allBooks.where(_incomplete).toList();
    setState(() => _total = todo.length);
    for (final book in todo) {
      if (_cancel || !mounted) break;
      try {
        final after = await scope.lookup.completeMissing(book);
        final changed = after.description != book.description ||
            after.pageCount != book.pageCount ||
            after.authors.length != book.authors.length ||
            after.coverUrl != book.coverUrl;
        final current = scope.library.byId(book.id);
        if (changed && current != null) {
          await scope.library.update(current.copyWith(
            description: current.description ?? after.description,
            pageCount: current.pageCount ?? after.pageCount,
            authors: current.authors.isEmpty ? after.authors : null,
            publisher: current.publisher ?? after.publisher,
            publishedDate: current.publishedDate ?? after.publishedDate,
            coverUrl: after.coverUrl,
          ));
          _improved++;
        }
      } catch (_) {
        // Sin conexión o sin datos: sigue con el siguiente.
      }
      if (mounted) setState(() => _done++);
    }
    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: const Text('Completar datos'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        if (_total == 0 && !_running)
          const Text('Todos tus libros ya tienen sus datos.')
        else ...[
          LinearProgressIndicator(
            value: _total == 0 ? null : _done / _total,
            color: AppColors.accent,
            backgroundColor: AppColors.sand,
          ),
          const SizedBox(height: 12),
          Text(_running
              ? 'Revisando $_done de $_total libros…'
              : 'Listo: completé $_improved de $_total libros.'),
        ],
      ]),
      actions: [
        if (_running)
          TextButton(
            onPressed: () => setState(() => _cancel = true),
            child: const Text('Detener'),
          )
        else
          FilledButton(
            style: AppTheme.filled(),
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
      ],
    );
  }
}
