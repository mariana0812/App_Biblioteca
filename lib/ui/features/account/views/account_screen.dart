import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../core/theme.dart';

/// Entrar o crear cuenta con correo y contraseña.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validate() {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Escribe un correo válido.';
    }
    if (_password.text.length < 8) {
      return 'La contraseña debe tener al menos 8 caracteres.';
    }
    return null;
  }

  Future<void> _run({required bool create}) async {
    final invalid = _validate();
    if (invalid != null) {
      setState(() {
        _error = invalid;
        _notice = null;
      });
      return;
    }
    final account = AppScope.of(context).account;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });

    String? error;
    String? notice;
    if (create) {
      final r = await account.signUp(_email.text, _password.text);
      error = r.error;
      notice = r.notice;
    } else {
      error = await account.signIn(_email.text, _password.text);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      _notice = notice;
    });
    if (error == null && notice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesión iniciada. Tus libros se están sincronizando.')),
      );
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Tu cuenta')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(Icons.auto_stories_outlined,
                  size: 48, color: theme.colorScheme.primary),
              const SizedBox(height: 14),
              Text('Tu biblioteca, en todos tus equipos',
                  textAlign: TextAlign.center, style: AppTheme.serif(28)),
              const SizedBox(height: 10),
              Text(
                'Entra con tu correo y tus libros se guardan en la nube: '
                'los ves igual en el computador y en el celular.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.inkSoft),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _email,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Correo',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _password,
                enabled: !_busy,
                obscureText: !_showPassword,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _run(create: false),
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  helperText: 'Mínimo 8 caracteres',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: _showPassword ? 'Ocultar' : 'Mostrar',
                    icon: Icon(
                        _showPassword ? Icons.visibility_off : Icons.visibility),
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_notice!,
                      style: TextStyle(color: theme.colorScheme.primary)),
                ),
              FilledButton(
                onPressed: _busy ? null : () => _run(create: false),
                style: AppTheme.filled().copyWith(
                    minimumSize: const WidgetStatePropertyAll(Size.fromHeight(50))),
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Entrar'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _busy ? null : () => _run(create: true),
                style: AppTheme.outlined().copyWith(
                    minimumSize: const WidgetStatePropertyAll(Size.fromHeight(50))),
                child: const Text('Crear cuenta'),
              ),
              const SizedBox(height: 20),
              Text(
                'Los libros que ya tienes en este equipo se suben a tu cuenta '
                'al entrar.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
