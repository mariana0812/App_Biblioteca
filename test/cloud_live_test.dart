// Prueba contra el proyecto real de Supabase. Solo corre cuando
// LIVE_CLOUD=1 (workflow "Probar la nube"); en las pruebas normales se omite.
// Crea una cuenta de prueba prueba-ci-...@example.com que se puede borrar
// luego desde Authentication > Users.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_libros/config.dart';
import 'package:gestor_libros/data/services/cloud_service.dart';
import 'package:gestor_libros/domain/models/book.dart';
import 'package:gestor_libros/domain/use_cases/sync_merge.dart';

void main() {
  final live = Platform.environment['LIVE_CLOUD'] == '1';

  test('cuenta y sincronización contra Supabase', () async {
    final cloud = CloudService(url: AppConfig.supabaseUrl, key: AppConfig.supabaseKey);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final email = 'prueba-ci-$stamp@example.com';
    final password = 'Prueba-$stamp!';

    final created = await cloud.signUp(email, password);
    expect(created, isNotNull,
        reason: 'Sin sesión al crear la cuenta: "Confirm email" sigue activo.');
    var s = created!;

    expect(await cloud.fetchBooks(s), isEmpty);

    final t1 = DateTime.utc(2026, 12, 19, 12, 0);
    final book = Book(id: 'libro1', title: 'Maus', authors: const ['Art Spiegelman'],
        isbn13: '9789585982673', addedAt: t1, updatedAt: t1);
    await cloud.upsertBooks(s, SyncPlan(push: [book]).remoteRows());
    var remote = await cloud.fetchBooks(s);
    expect(remote.single.toBook()!.title, 'Maus');
    expect(remote.single.updatedAt.isAtSameMomentAs(t1), isTrue);

    final t2 = t1.add(const Duration(minutes: 5));
    await cloud.upsertBooks(
        s, SyncPlan(push: [book.copyWith(title: 'Maus (edición completa)', updatedAt: t2)]).remoteRows());
    remote = await cloud.fetchBooks(s);
    expect(remote, hasLength(1));
    expect(remote.single.toBook()!.title, 'Maus (edición completa)');

    await cloud.upsertBooks(s, SyncPlan(pushDeletions: {'libro1': t2.add(const Duration(minutes: 1))}).remoteRows());
    remote = await cloud.fetchBooks(s);
    expect(remote.single.deleted, isTrue);

    await cloud.saveCollections(s, ['Varios', 'Ciencia ficción']);
    expect(await cloud.fetchCollections(s), ['Varios', 'Ciencia ficción']);

    s = await cloud.refresh(s);
    expect(await cloud.fetchBooks(s), hasLength(1));

    final again = await cloud.signIn(email, password);
    expect(again.userId, s.userId);
    await expectLater(cloud.signIn(email, 'otra-clave-mala'),
        throwsA(isA<CloudException>().having((e) => e.message, 'message',
            'Correo o contraseña incorrectos.')));
    await cloud.signOut(again);
  }, skip: live ? false : 'Solo con LIVE_CLOUD=1');
}
