import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Paleta: papel crema, tinta cálida y acento terracota.
abstract final class AppColors {
  static const cream = Color(0xFFFBF8F3);
  static const sand = Color(0xFFF1EADF);
  static const sandDeep = Color(0xFFEFE6DA);
  static const panel = Color(0xFFF3ECE2);
  static const sidebar = Color(0xFFF6F1EA);
  static const card = Color(0xFFFFFDF9);
  static const line = Color(0xFFECE3D7);
  static const border = Color(0xFFDCCFBF);
  static const ink = Color(0xFF2B2420);
  static const inkSoft = Color(0xFF5E534B);
  static const muted = Color(0xFF6E6259);
  static const accent = Color(0xFFB9512F);
  static const accentText = Color(0xFFA8472C);
  static const ok = Color(0xFF3F6B39);
}

abstract final class AppTheme {
  /// Títulos en serif (Playfair Display).
  static TextStyle serif(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.ink,
  }) =>
      GoogleFonts.playfairDisplay(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.2,
      );

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      primary: AppColors.accent,
      surface: AppColors.cream,
    );
    final textTheme = GoogleFonts.interTextTheme(
      ThemeData(useMaterial3: true).textTheme,
    ).apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.cream,
      textTheme: textTheme,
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
        hintStyle: const TextStyle(color: AppColors.muted),
        prefixIcon: const Icon(Icons.search, color: AppColors.muted, size: 20),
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
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      );

  /// Botón con borde claro ("Editar datos", "Exportar"…).
  static ButtonStyle outlined() => OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        backgroundColor: AppColors.card,
        side: const BorderSide(color: AppColors.border),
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
