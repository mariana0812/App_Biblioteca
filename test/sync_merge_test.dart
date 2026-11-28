import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_libros/domain/models/book.dart';
import 'package:gestor_libros/domain/use_cases/sync_merge.dart';

DateTime t(int minute) => DateTime.utc(2026, 11, 28, 10, minute);

Book book(String id, String title, int minute) => Book(
      id: id,
      title: title,
      addedAt: t(0),
      updatedAt: t(minute),
    );

RemoteBook remote(String id, String title, int minute, {bool deleted = false}) =>
    RemoteBook(
      id: id,
      data: deleted ? null : book(id, title, minute).toJson(),
      updatedAt: t(minute),
      deleted: deleted,
    );

void main() {
  test('sube lo nuevo de aquí y baja lo nuevo de la nube', () {
    final plan = planSync(
      local: [book('a', 'Solo aquí', 1), book('b', 'Editado aquí', 5)],
      tombstones: const {},
      remote: [remote('b', 'Viejo', 2), remote('c', 'Solo en la nube', 3)],
    );
    expect(plan.push.map((b) => b.id), ['a', 'b']);
    expect(plan.apply.map((b) => b.title), ['Solo en la nube']);
    expect(plan.remove, isEmpty);
  });

  test('gana la edición más reciente de la nube', () {
    final plan = planSync(
      local: [book('a', 'Viejo', 1)],
      tombstones: const {},
      remote: [remote('a', 'Nuevo', 4)],
    );
    expect(plan.push, isEmpty);
    expect(plan.apply.single.title, 'Nuevo');
    expect(plan.apply.single.updatedAt, t(4));
  });

  test('borrados en ambos sentidos', () {
    final plan = planSync(
      local: [book('a', 'Lo borraron en otro equipo', 1)],
      tombstones: {'b': t(6)},
      remote: [
        remote('a', '', 3, deleted: true),
        remote('b', 'Lo borré aquí', 2),
      ],
    );
    expect(plan.remove, ['a']);
    expect(plan.pushDeletions.keys, ['b']);
    expect(plan.resolvedTombstones, {'b'});
    final rows = plan.remoteRows();
    expect(rows.single['deleted'], isTrue);
  });

  test('nada que hacer si todo coincide', () {
    final plan = planSync(
      local: [book('a', 'Igual', 2)],
      tombstones: const {},
      remote: [remote('a', 'Igual', 2)],
    );
    expect(plan.changesLocal, isFalse);
    expect(plan.changesRemote, isFalse);
  });
}
