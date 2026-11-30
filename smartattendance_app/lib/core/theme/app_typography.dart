// ============================================================================
// ARCHIVO: app_typography.dart
// QUÉ HACE: Define la jerarquía tipográfica editorial iOS/Material 3 con
//           soporte de kerning, ligaduras y figuras tabulares.
// PARA QUÉ SIRVE: Desacopla la definición de `TextTheme` de `app_theme.dart`
//                 manteniendo ambos archivos bajo 199 líneas físicas (SRP).
// CÓMO FUNCIONA: Construye `TextTheme` contrastado sobre `AppColors` para
//                modo claro y modo oscuro azul noche.
// POR QUÉ: Asegura textos 100% legibles en ambos temas sin duplicar estilos.
// ============================================================================

import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Fuentes del sistema iOS/Android y características OpenType compartidas.
abstract final class AppTypography {
  static const List<String> iosFontFallbacks = [
    '-apple-system',
    'BlinkMacSystemFont',
    'SF Pro Text',
    'SF Pro Display',
    'Roboto',
    'sans-serif',
  ];

  static const List<FontFeature> editorialFeatures = [
    FontFeature.enable('kern'),
    FontFeature.enable('liga'),
    FontFeature.tabularFigures(),
  ];

  /// Construye la escala tipográfica contrastada para claro u oscuro.
  static TextTheme buildTextTheme(bool dark) {
    final primary = dark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondary =
        dark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    TextStyle style(double size, FontWeight weight, {bool muted = false}) =>
        TextStyle(
          fontFamilyFallback: iosFontFallbacks,
          fontFeatures: editorialFeatures,
          fontSize: size,
          fontWeight: weight,
          height: 1.35,
          color: muted ? secondary : primary,
        );

    return TextTheme(
      displayLarge: style(28, FontWeight.w700),
      displayMedium: style(24, FontWeight.w700),
      headlineLarge: style(20, FontWeight.w700),
      headlineMedium: style(18, FontWeight.w600),
      titleLarge: style(17, FontWeight.w600),
      titleMedium: style(15, FontWeight.w600),
      bodyLarge: style(15, FontWeight.w400),
      bodyMedium: style(13.5, FontWeight.w400),
      bodySmall: style(12, FontWeight.w400, muted: true),
      labelLarge: style(13.5, FontWeight.w600),
      labelSmall: style(11.5, FontWeight.w600, muted: true),
    );
  }
}
