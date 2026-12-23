import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'data/repositories/book_lookup_repository.dart';
import 'data/services/invoice_pdf_service.dart';
import 'ui/core/theme.dart';
import 'ui/features/account/view_models/account_view_model.dart';
import 'ui/features/home/home_shell.dart';
import 'ui/features/library/view_models/library_view_model.dart';
import 'ui/features/settings/view_models/appearance_view_model.dart';

class GestorLibrosApp extends StatefulWidget {
  const GestorLibrosApp({
    super.key,
    required this.library,
    required this.lookup,
    required this.invoices,
    required this.account,
    required this.appearance,
  });

  final LibraryViewModel library;
  final BookLookupRepository lookup;
  final InvoicePdfService invoices;
  final AccountViewModel account;
  final AppearanceViewModel appearance;

  @override
  State<GestorLibrosApp> createState() => _GestorLibrosAppState();
}

class _GestorLibrosAppState extends State<GestorLibrosApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.appearance.addListener(_applyPalette);
    _choosePalette();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.appearance.removeListener(_applyPalette);
    super.dispose();
  }

  /// En modo automático, sigue al sistema cuando cambia de claro a oscuro.
  @override
  void didChangePlatformBrightness() {
    if (widget.appearance.mode == AppearanceMode.system) _applyPalette();
  }

  /// Elige la paleta según el modo; devuelve true si cambió.
  bool _choosePalette() {
    final systemDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    final dark = switch (widget.appearance.mode) {
      AppearanceMode.dark => true,
      AppearanceMode.light => false,
      AppearanceMode.system => systemDark,
    };
    final next = dark ? Palette.dark : Palette.light;
    if (identical(next, AppColors.palette)) return false;
    AppColors.use(next);
    return true;
  }

  void _applyPalette() {
    if (!_choosePalette()) {
      setState(() {}); // solo cambió la opción elegida
      return;
    }
    setState(() {});
    // Los colores se leen al dibujar, así que se vuelve a dibujar todo
    // (sin cerrar pantallas ni perder lo que estabas haciendo).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void mark(Element e) {
        e.markNeedsBuild();
        e.visitChildren(mark);
      }

      (context as Element).visitChildren(mark);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      library: widget.library,
      lookup: widget.lookup,
      invoices: widget.invoices,
      account: widget.account,
      appearance: widget.appearance,
      child: MaterialApp(
        title: 'Mi biblioteca',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.current(),
        themeAnimationDuration: Duration.zero,
        home: const HomeShell(),
      ),
    );
  }
}
