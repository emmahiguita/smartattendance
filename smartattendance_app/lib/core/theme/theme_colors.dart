// ============================================================================
// ARCHIVO: theme_colors.dart
// QUÉ HACE: Extensiones de `BuildContext` para resolver colores adaptativos
//           según el tema activo (Claro / Oscuro Azul Noche).
// PARA QUÉ SIRVE: Evita colores quemados ilegibles en textos, fondos y bordes.
// CÓMO FUNCIONA: Evalúa `Theme.of(this).brightness == Brightness.dark` y
//                devuelve tokens contrastados de `AppColors`.
// POR QUÉ: Garantiza legibilidad uniforme y bajo acoplamiento (< 199 líneas).
// ============================================================================

import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Getters semánticos adaptativos sobre `BuildContext` para Claro y Oscuro.
extension ThemeColorsX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get cPrimary =>
      isDark ? const Color(0xFF60A5FA) : AppColors.primary;

  Color get cTextPrimary =>
      isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;

  Color get cTextSecondary =>
      isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

  Color get cTextTertiary =>
      isDark ? const Color(0xFF9FB0C7) : AppColors.textTertiary;

  Color get cSurface => isDark ? AppColors.darkSurface : AppColors.surface;

  Color get cBackground =>
      isDark ? AppColors.darkBackground : AppColors.background;

  Color get cBackgroundSecondary =>
      isDark ? const Color(0xFF102038) : AppColors.backgroundSecondary;

  Color get cBorder =>
      isDark ? AppColors.darkBorder : AppColors.borderColor;

  Color get cGray => isDark ? AppColors.darkTextSecondary : AppColors.titanium;

  Color get cGray2 =>
      isDark ? const Color(0xFF9FB0C7) : AppColors.systemGray2;

  Color get cGray4 =>
      isDark ? Colors.white.withValues(alpha: 0.16) : AppColors.systemGray4;

  Color get cGray5 =>
      isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.systemGray5;

  Color get cWhite => isDark ? const Color(0xFF0E1B2E) : Colors.white;

  LinearGradient get cGradientBackground => isDark
      ? const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF07101E), Color(0xFF0A1628)],
        )
      : const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF7F9FC), Color(0xFFEEF3FA)],
        );
}
