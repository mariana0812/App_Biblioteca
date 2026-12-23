import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app_scope.dart';
import '../../domain/models/book.dart';
import 'platform.dart';
import 'theme.dart';

enum _Source { camera, gallery, file }

/// Elige una portada (foto, galería o archivo) y devuelve su enlace o ruta.
/// Con sesión iniciada la sube a la nube; si no, la guarda en este equipo.
Future<String?> pickCover(BuildContext context) async {
  final source = await showModalBottomSheet<_Source>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.card,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Portada', style: AppTheme.serif(20)),
        const SizedBox(height: 8),
        if (isMobile) ...[
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, color: AppColors.accent),
            title: const Text('Tomar foto'),
            onTap: () => Navigator.pop(ctx, _Source.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: AppColors.accent),
            title: const Text('Elegir de la galería'),
            onTap: () => Navigator.pop(ctx, _Source.gallery),
          ),
        ] else
          ListTile(
            leading: const Icon(Icons.image_outlined, color: AppColors.accent),
            title: const Text('Elegir una imagen'),
            subtitle: const Text('JPG, PNG o WEBP'),
            onTap: () => Navigator.pop(ctx, _Source.file),
          ),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (source == null || !context.mounted) return null;

  final scope = AppScope.of(context);
  final messenger = ScaffoldMessenger.of(context);

  late List<int> bytes;
  String ext = 'jpg';
  try {
    if (source == _Source.file) {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Elige la imagen de la portada',
        type: FileType.image,
      );
      if (file == null) return null;
      bytes = await file.readAsBytes();
      ext = (file.extension ?? 'jpg').toLowerCase();
    } else {
      final x = await ImagePicker().pickImage(
        source: source == _Source.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1000,
        imageQuality: 85,
      );
      if (x == null) return null;
      bytes = await x.readAsBytes();
      final e = p.extension(x.name).replaceFirst('.', '');
      if (e.isNotEmpty) ext = e.toLowerCase();
    }
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('No se pudo abrir la imagen: $e')));
    return null;
  }

  final account = scope.account;
  if (account.signedIn) {
    try {
      return await account.uploadCover(bytes, ext);
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text('$e La guardé solo en este equipo.'),
      ));
    }
  }
  return _saveLocal(bytes, ext);
}

Future<String> _saveLocal(List<int> bytes, String ext) async {
  final dir = Directory(p.join((await getApplicationSupportDirectory()).path, 'portadas'));
  await dir.create(recursive: true);
  final file = File(p.join(dir.path, '${DateTime.now().millisecondsSinceEpoch}.$ext'));
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

/// Abre la búsqueda del libro en Buscalibre en el navegador.
Future<void> openInBuscalibre(BuildContext context, Book book) async {
  final q = book.isbn13 ??
      [book.title, if (book.authors.isNotEmpty) book.authors.first].join(' ');
  final uri = Uri.https('www.buscalibre.com.co', '/libros/search', {'q': q});
  final messenger = ScaffoldMessenger.of(context);
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok) {
    messenger.showSnackBar(const SnackBar(content: Text('No se pudo abrir el navegador.')));
  }
}
