import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Guarda la biblioteca en un archivo JSON en la carpeta de datos de la app.
/// Antes de cada escritura deja una copia `.bak` por si algo sale mal.
class LocalStorageService {
  LocalStorageService({this.fileName = 'biblioteca.json'});

  final String fileName;

  Future<File> file() async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    return File(p.join(dir.path, fileName));
  }

  Future<Map<String, dynamic>?> read() async => _readFile(await file());

  Future<Map<String, dynamic>?> readBackup() async {
    final f = await file();
    return _readFile(File('${f.path}.bak'));
  }

  Future<Map<String, dynamic>?> _readFile(File f) async {
    if (!await f.exists()) return null;
    final text = await f.readAsString();
    if (text.trim().isEmpty) return null;
    return Map<String, dynamic>.from(jsonDecode(text) as Map);
  }

  Future<void> delete() async {
    final f = await file();
    for (final path in [f.path, '${f.path}.bak', '${f.path}.tmp']) {
      final x = File(path);
      if (await x.exists()) await x.delete();
    }
  }

  Future<void> write(Map<String, dynamic> data) async {
    final f = await file();
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data),
      flush: true,
    );
    if (await f.exists()) {
      await f.copy('${f.path}.bak');
      await f.delete();
    }
    await tmp.rename(f.path);
  }
}
