import '../models/book.dart';

/// Un libro tal como está guardado en la nube.
class RemoteBook {
  const RemoteBook({
    required this.id,
    required this.data,
    required this.updatedAt,
    this.deleted = false,
  });

  final String id;
  final Map<String, dynamic>? data;
  final DateTime updatedAt;
  final bool deleted;

  Book? toBook() {
    final d = data;
    if (deleted || d == null) return null;
    return Book.fromJson({...d, 'id': id}).copyWith(updatedAt: updatedAt);
  }
}

/// Qué hay que hacer para que el equipo y la nube queden iguales.
class SyncPlan {
  const SyncPlan({
    this.push = const [],
    this.pushDeletions = const {},
    this.apply = const [],
    this.remove = const [],
    this.resolvedTombstones = const {},
  });

  /// Libros del equipo más nuevos que en la nube: se suben.
  final List<Book> push;

  /// Borrados hechos en el equipo que la nube aún no conoce.
  final Map<String, DateTime> pushDeletions;

  /// Libros de la nube más nuevos que en el equipo: se guardan aquí.
  final List<Book> apply;

  /// Libros que se borraron en otro equipo: se quitan aquí.
  final List<String> remove;

  /// Borrados locales que ya no hace falta recordar.
  final Set<String> resolvedTombstones;

  bool get changesLocal => apply.isNotEmpty || remove.isNotEmpty;
  bool get changesRemote => push.isNotEmpty || pushDeletions.isNotEmpty;

  List<Map<String, dynamic>> remoteRows() => [
        for (final b in push)
          {
            'id': b.id,
            'data': b.toJson(),
            'updated_at': b.updatedAt.toUtc().toIso8601String(),
            'deleted': false,
          },
        for (final e in pushDeletions.entries)
          {
            'id': e.key,
            'data': <String, dynamic>{},
            'updated_at': e.value.toUtc().toIso8601String(),
            'deleted': true,
          },
      ];
}

/// Fusiona por libro: gana el cambio más reciente (crear, editar o borrar).
SyncPlan planSync({
  required List<Book> local,
  required Map<String, DateTime> tombstones,
  required List<RemoteBook> remote,
}) {
  final remoteById = {for (final r in remote) r.id: r};
  final localIds = <String>{};
  final push = <Book>[];
  final pushDeletions = <String, DateTime>{};
  final apply = <Book>[];
  final remove = <String>[];
  final resolved = <String>{};

  for (final b in local) {
    localIds.add(b.id);
    final r = remoteById[b.id];
    if (r == null) {
      push.add(b);
    } else if (r.deleted) {
      if (r.updatedAt.isBefore(b.updatedAt)) {
        push.add(b);
      } else {
        remove.add(b.id);
      }
    } else if (b.updatedAt.isAfter(r.updatedAt)) {
      push.add(b);
    } else if (r.updatedAt.isAfter(b.updatedAt)) {
      final book = r.toBook();
      if (book != null) apply.add(book);
    }
  }

  for (final e in tombstones.entries) {
    if (localIds.contains(e.key)) {
      resolved.add(e.key);
      continue;
    }
    final r = remoteById[e.key];
    if (r == null || r.deleted) {
      resolved.add(e.key);
    } else if (!e.value.isBefore(r.updatedAt)) {
      pushDeletions[e.key] = e.value;
      resolved.add(e.key);
    } else {
      // En otro equipo lo editaron después de que aquí se borró: vuelve.
      final book = r.toBook();
      if (book != null) apply.add(book);
      resolved.add(e.key);
    }
  }

  for (final r in remote) {
    if (localIds.contains(r.id) || tombstones.containsKey(r.id)) continue;
    final book = r.toBook();
    if (book != null) apply.add(book);
  }

  return SyncPlan(
    push: push,
    pushDeletions: pushDeletions,
    apply: apply,
    remove: remove,
    resolvedTombstones: resolved,
  );
}
