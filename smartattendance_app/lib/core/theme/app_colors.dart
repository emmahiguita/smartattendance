// ============================================================================
// ARCHIVO: app_colors.dart
// QUÉ HACE: Centraliza la paleta oficial Royal Blue y neutros de alto contraste
//           para tema claro y tema oscuro azul noche profesional.
// PARA QUÉ SIRVE: Fuente única de verdad cromática con legibilidad AAA en ambos
//                 modos, evitando botones blancos con texto blanco o grises lavados.
// CÓMO FUNCIONA: Define tokens semánticos Royal Blue (`#003882` / `#3B82F6`),
//                fondo nocturno `#07101E` y superficies `#0E1B2E` / `#FFFFFF`.
// POR QUÉ: Cumple diseño Material Expressive + Liquid Glass iOS (< 199 líneas).
// ============================================================================

import 'package:flutter/material.dart';

// ignore_for_file: non_constant_identifier_names

/// Paleta cromática y tokens de diseño globales de BuenTiempo.
abstract final class AppColors {
  // ── Núcleo Corporativo Royal Blue ──
  static const Color primary = Color(0xFF003882);
  static const Color primaryDark = Color(0xFF3B82F6);
  static const Color accent = Color(0xFF0A66C2);
  static const Color graphite = Color(0xFF1E293B);
  static const Color silver = Color(0xFFEAF0F8);
  static const Color titanium = Color(0xFF64748B);
  static const Color snow = Color(0xFFF7F9FC);

  // ── Semántica de Negocio y Estados (Contraste verificado en Claro/Oscuro) ──
  static const Color success = Color(0xFF16A34A);
  static const Color successDark = Color(0xFF30D158);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color errorDark = Color(0xFFFF453A);
  static const Color systemGreen = success;
  static const Color systemGreenDark = successDark;
  static const Color systemRed = error;
  static const Color systemRedDark = errorDark;
  static const Color systemOrange = warning;
  static const Color systemBlue = accent;
  static const Color accentIndigo = Color(0xFF3B82F6);
  static const Color accentIndigoDark = Color(0xFF60A5FA);

  // ── Superficies y Fondos Modo Claro ──
  static const Color background = Color(0xFFF7F9FC);
  static const Color backgroundSecondary = silver;
  static const Color surface = Color(0xFFFFFFFF);
  static const Color borderColor = Color(0xFFD6E0EC);
  static const Color separator = Color(0xFFDCE4F0);

  // ── Tipografía Modo Claro (Contraste AAA) ──
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF334155);
  static const Color textTertiary = Color(0xFF475569);

  // ── Modo Oscuro Azul Noche Profundo Profesional (#07101E) ──
  static const Color darkBackground = Color(0xFF07101E);
  static const Color darkSurface = Color(0xFF0E1B2E);
  static const Color darkBorder = Color(0x26FFFFFF);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFC2CEE0);

  // ── Grises Auxiliares y Compatibilidad ──
  static const Color systemGray = titanium;
  static const Color systemGray2 = Color(0xFF64748B);
  static const Color systemGray3 = Color(0xFF94A3B8);
  static const Color systemGray4 = Color(0xFFCBD5E1);
  static const Color systemGray5 = Color(0xFFE2E8F0);
  static const Color systemGray6 = Color(0xFFF1F5F9);
  static const Color secondary = accentIndigo;
  static const Color onSurface = textPrimary;
  static const Color onSurfaceVariant = textSecondary;
  static const Color outline = borderColor;
  static const Color outlineVariant = systemGray4;
  static const Color surfaceContainerLow = surface;
  static const Color surfaceContainerHighest = systemGray6;
  static const Color primaryFixed = Color(0xFFE2ECF5);
  static const Color secondaryContainer = Color(0xFFE2ECF5);
  static const Color errorContainer = Color(0xFFFDE8E8);

  // ── Gradientes Corporativos ──
  static const LinearGradient metallicSteelGradient = LinearGradient(
    colors: [Color(0xFF003882), Color(0xFF041E42)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient silverSheenGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), silver],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const LinearGradient gradientAttendance = metallicSteelGradient;
  static const LinearGradient gradientQR = metallicSteelGradient;
  static const LinearGradient gradientHistory = LinearGradient(
    colors: [success, Color(0xFF15803D)],
  );
}

/// Tokens dimensionales compartidos para espaciado, radios y objetivos táctiles.
abstract final class DesignTokens {
  static const double radiusXS = 6.0;
  static const double radiusSmall = 8.0;
  static const double radiusButton = 12.0;
  static const double radiusMedium = 12.0;
  static const double radiusCard = 14.0;
  static const double radiusPanel = 16.0;
  static const double radiusLarge = 18.0;
  static const double radiusXL = 22.0;
  static const double radiusPanelLarge = 22.0;
  static const double radiusPill = 999.0;

  static const double borderWidth = 0.7;
  static const double buttonHeight = 48.0;
  static const double minTouchTargetSize = 48.0;

  static const double spaceXS = 4.0;
  static const double space4 = 4.0;
  static const double spaceS = 8.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double spaceM = 16.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double spaceL = 24.0;
  static const double space24 = 24.0;
  static const double spaceXL = 32.0;
  static const double space32 = 32.0;
  static const double space40 = 40.0;
  static const double spaceXXL = 48.0;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: 16);
  static const EdgeInsets cardPadding = EdgeInsets.all(14);

  static List<BoxShadow> get cardShadow => const [];
  static List<BoxShadow> cardShadowColored(Color color) => const [];
}
