import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/dialogs.dart';
import '../view_models/account_view_model.dart';
import 'account_screen.dart';

Future<void> openAccountScreen(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<bool>(builder: (_) => const AccountScreen()));

String describeLastSync(DateTime? t) {
  if (t == null) return 'Aún no se ha sincronizado';
  final diff = DateTime.now().difference(t);
  if (diff.inMinutes < 1) return 'Sincronizado hace un momento';
  if (diff.inMinutes < 60) return 'Sincronizado hace ${diff.inMinutes} min';
  final hh = t.hour.toString().padLeft(2, '0');
  final mm = t.minute.toString().padLeft(2, '0');
  return 'Sincronizado a las $hh:$mm';
}

/// Icono de nube para la barra superior: estado y acceso rápido.
class SyncStatusButton extends StatelessWidget {
  const SyncStatusButton({super.key});

  @override
  Widget build(BuildContext context) {
    final account = AppScope.of(context).account;
    if (!account.available) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) {
        if (!account.signedIn) {
          return IconButton(
            tooltip: 'Sin cuenta: los libros solo están en este equipo',
            icon: const Icon(Icons.cloud_off_outlined),
            onPressed: () => openAccountScreen(context),
          );
        }
        final (IconData icon, String tip) = switch (account.status) {
          SyncStatus.syncing => (Icons.cloud_sync_outlined, 'Sincronizando…'),
          SyncStatus.error => (
              Icons.cloud_off,
              account.error ?? 'Error al sincronizar'
            ),
          SyncStatus.idle => (
              Icons.cloud_done_outlined,
              describeLastSync(account.lastSync)
            ),
        };
        return IconButton(
          tooltip: '$tip · Toca para sincronizar',
          icon: Icon(icon),
          onPressed: account.status == SyncStatus.syncing ? null : account.sync,
        );
      },
    );
  }
}

/// Tarjeta de la cuenta para la pantalla de configuración.
class AccountCard extends StatelessWidget {
  const AccountCard({super.key});

  Future<void> _signOut(BuildContext context, AccountViewModel account) async {
    final ok = await confirmDialog(
      context,
      title: 'Cerrar sesión',
      message: 'Tus libros quedan guardados en la nube, pero se quitarán de '
          'este equipo hasta que vuelvas a entrar.',
      confirmLabel: 'Cerrar sesión',
    );
    if (!ok || !context.mounted) return;
    final error = await account.signOut();
    if (error == null || !context.mounted) return;
    final force = await confirmDialog(
      context,
      title: 'No se pudo sincronizar',
      message: '$error\n\nSi cierras sesión ahora, los cambios que no se '
          'alcanzaron a subir se perderán.',
      confirmLabel: 'Cerrar de todas formas',
    );
    if (force) await account.signOut(force: true);
  }

  @override
  Widget build(BuildContext context) {
    final account = AppScope.of(context).account;
    if (!account.available) return const SizedBox.shrink();
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: account,
      builder: (context, _) {
        if (!account.signedIn) {
          return Card(
            elevation: 0,
            color: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.line),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.cloud_off_outlined),
                    title: Text('Sin cuenta'),
                    subtitle: Text(
                        'Tus libros solo están en este equipo. Con una cuenta '
                        'los ves también en el celular y no los pierdes si '
                        'cambias de computador.'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    style: AppTheme.filled(),
                    onPressed: () => openAccountScreen(context),
                    icon: const Icon(Icons.login),
                    label: const Text('Iniciar sesión o crear cuenta'),
                  ),
                ],
              ),
            ),
          );
        }

        final syncing = account.status == SyncStatus.syncing;
        final statusText = switch (account.status) {
          SyncStatus.syncing => 'Sincronizando…',
          SyncStatus.error => account.error ?? 'Error al sincronizar',
          SyncStatus.idle => describeLastSync(account.lastSync),
        };
        return Card(
          elevation: 0,
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.line),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    account.status == SyncStatus.error
                        ? Icons.cloud_off
                        : Icons.cloud_done_outlined,
                    color: account.status == SyncStatus.error
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                  title: Text(account.email ?? 'Tu cuenta'),
                  subtitle: Text(
                    statusText,
                    style: account.status == SyncStatus.error
                        ? TextStyle(color: theme.colorScheme.error)
                        : null,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      style: AppTheme.outlined(),
                      onPressed: syncing ? null : account.sync,
                      icon: const Icon(Icons.sync),
                      label: const Text('Sincronizar ahora'),
                    ),
                    TextButton.icon(
                      onPressed: syncing ? null : () => _signOut(context, account),
                      icon: const Icon(Icons.logout),
                      label: const Text('Cerrar sesión'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
