import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../core/format.dart';
import '../../account/views/account_widgets.dart';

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
      appBar: AppBar(title: const Text('Config')),
      body: ListenableBuilder(
        listenable: library,
        builder: (context, _) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const AccountCard(),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _Stat('${library.allBooks.length}', 'títulos'),
                        _Stat('${library.totalCopies}', 'ejemplares'),
                        _Stat('${library.collections.length}', 'colecciones'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  color: Colors.white,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.download),
                        title: const Text('Exportar respaldo'),
                        subtitle: const Text('Guarda toda tu biblioteca en un archivo .json'),
                        onTap: () => _export(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.upload),
                        title: const Text('Importar respaldo'),
                        subtitle: const Text('Agrega los libros de un .json (no borra nada)'),
                        onTap: () => _import(context),
                      ),
                      const Divider(height: 1),
                      FutureBuilder<String>(
                        future: library.dataFilePath(),
                        builder: (context, snap) => ListTile(
                          leading: const Icon(Icons.folder_outlined),
                          title: const Text('Dónde se guardan tus datos'),
                          subtitle: SelectableText(snap.data ?? '…'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Los datos de los libros vienen de Google Books y Open Library.',
                    style: TextStyle(color: Colors.black54),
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

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.black54)),
      ],
    );
  }
}
