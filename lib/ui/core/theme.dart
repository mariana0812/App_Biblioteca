import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colores de un tema (claro u oscuro).
class Palette {
  const Palette({
    required this.brightness,
    required this.cream,
    required this.sand,
    required this.sandDeep,
    required this.panel,
    required this.sidebar,
    required this.card,
    required this.line,
    required this.border,
    required this.ink,
    required this.inkSoft,
    required this.muted,
    required this.accent,
    required this.accentText,
    required this.accentSoft,
    required this.accentDeep,
    required this.ok,
    required this.warn,
    required this.track,
    required this.trackDeep,
    required this.selected,
    required this.shadow,
  });

  final Brightness brightness;
  final Color cream, sand, sandDeep, panel, sidebar, card, line, border;
  final Color ink, inkSoft, muted, accent, accentText, accentSoft, accentDeep, ok, warn;
  final Color track, trackDeep, selected, shadow;

  /// Papel crema, tinta cálida y acento terracota.
  static const light = Palette(
    brightness: Brightness.light,
    cream: Color(0xFFFBF8F3),
    sand: Color(0xFFF1EADF),
    sandDeep: Color(0xFFEFE6DA),
    panel: Color(0xFFF3ECE2),
    sidebar: Color(0xFFF6F1EA),
    card: Color(0xFFFFFDF9),
    line: Color(0xFFECE3D7),
    border: Color(0xFFDCCFBF),
    ink: Color(0xFF2B2420),
    inkSoft: Color(0xFF5E534B),
    muted: Color(0xFF6E6259),
    accent: Color(0xFFB9512F),
    accentText: Color(0xFFA8472C),
    accentSoft: Color(0xFFF6E1D8),
    accentDeep: Color(0xFF9A3F22),
    ok: Color(0xFF3F6B39),
    warn: Color(0xFF80520E),
    track: Color(0xFFEDE4D8),
    trackDeep: Color(0xFFE2D4C3),
    selected: Color(0xFFEBDFD2),
    shadow: Color(0x1F3C2814),
  );

  /// Noche: café oscuro con letras crema y el mismo acento, más claro.
  static const dark = Palette(
    brightness: Brightness.dark,
    cream: Color(0xFF1B1714),
    sand: Color(0xFF2A2420),
    sandDeep: Color(0xFF2F2823),
    panel: Color(0xFF221D1A),
    sidebar: Color(0xFF201B18),
    card: Color(0xFF26201C),
    line: Color(0xFF362E28),
    border: Color(0xFF4B4038),
    ink: Color(0xFFF2EAE0),
    inkSoft: Color(0xFFD3C7BA),
    muted: Color(0xFFA69889),
    accent: Color(0xFFD9774B),
    accentText: Color(0xFFE8916B),
    accentSoft: Color(0xFF4A2B1F),
    accentDeep: Color(0xFFF0A27E),
    ok: Color(0xFF93C188),
    warn: Color(0xFFE3B865),
    track: Color(0xFF3A312B),
    trackDeep: Color(0xFF453A33),
    selected: Color(0xFF3A2F28),
    shadow: Color(0x66000000),
  );
}

/// Colores actuales de la app. Cambian cuando eliges modo claro u oscuro.
abstract final class AppColors {
  static Palette _p = Palette.light;
  static Palette get palette => _p;
  static bool get isDark => _p.brightness == Brightness.dark;
  static void use(Palette p) => _p = p;

  static Color get cream => _p.cream;
  static Color get sand => _p.sand;
  static Color get sandDeep => _p.sandDeep;
  static Color get panel => _p.panel;
  static Color get sidebar => _p.sidebar;
  static Color get card => _p.card;
  static Color get line => _p.line;
  static Color get border => _p.border;
  static Color get ink => _p.ink;
  static Color get inkSoft => _p.inkSoft;
  static Color get muted => _p.muted;
  static Color get accent => _p.accent;
  static Color get accentText => _p.accentText;
  static Color get accentSoft => _p.accentSoft;
  static Color get accentDeep => _p.accentDeep;
  static Color get ok => _p.ok;
  static Color get warn => _p.warn;
  static Color get track => _p.track;
  static Color get trackDeep => _p.trackDeep;
  static Color get selected => _p.selected;
  static Color get shadow => _p.shadow;
}

abstract final class AppTheme {
  /// Títulos en serif (Playfair Display).
  static TextStyle serif(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
  }) =>
      GoogleFonts.playfairDisplay(
        fontSize: size,
        fontWeight: weight,
        color: color ?? AppColors.ink,
        height: 1.2,
      );

  /// Tema de Material con la paleta actual.
  static ThemeData current() {
    final p = AppColors.palette;
    final scheme = ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: p.brightness,
      primary: p.accent,
      onPrimary: Colors.white,
      surface: p.cream,
      onSurface: p.ink,
      onSurfaceVariant: p.inkSoft,
      surfaceContainerHighest: p.sand,
      surfaceContainerHigh: p.card,
      surfaceContainer: p.card,
      surfaceContainerLow: p.card,
      outline: p.border,
      outlineVariant: p.line,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      canvasColor: p.cream,
      cardColor: p.card,
      dialogTheme: DialogThemeData(backgroundColor: p.card),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.card),
      popupMenuTheme: PopupMenuThemeData(color: p.card),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.ink,
        contentTextStyle: TextStyle(color: p.cream),
      ),
      scaffoldBackgroundColor: AppColors.cream,
      fontFamily: GoogleFonts.inter().fontFamily,
      dividerColor: AppColors.line,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    );
  }

  /// Campo de texto relleno, sin borde (buscadores).
  static InputDecoration searchField(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: AppColors.muted),
        prefixIcon: Icon(Icons.search, color: AppColors.muted, size: 20),
        filled: true,
        fillColor: AppColors.sand,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

  /// Campo de formulario con borde suave.
  static InputDecoration field(String label, {String? helper}) =>
      InputDecoration(
        labelText: label,
        helperText: helper,
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.border),
        ),
      );

  /// Botón con borde claro ("Editar datos", "Exportar"…).
  static ButtonStyle outlined() => OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        backgroundColor: AppColors.card,
        side: BorderSide(color: AppColors.border),
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w500),
      );

  /// Botón terracota principal.
  static ButtonStyle filled() => FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      );
}
