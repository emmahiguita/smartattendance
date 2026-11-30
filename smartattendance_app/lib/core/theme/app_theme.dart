// ============================================================================
// ARCHIVO: app_theme.dart
// QUÉ HACE: Configura los temas Material 3 + Cupertino (Claro y Oscuro Azul
//           Noche #07101E) con transiciones nativas iOS y botones legibles.
// PARA QUÉ SIRVE: Garantiza contraste AA/AAA en textos, campos, botones y
//                 diálogos en toda la aplicación multiplataforma.
// CÓMO FUNCIONA: Define `ColorScheme`, `FilledButtonTheme`, `ElevatedButtonTheme`,
//                `TextButtonTheme` e `InputDecorationTheme` sobre `AppColors`.
// POR QUÉ: Elimina botones blancos sobre texto blanco y cumple <= 199 líneas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_component_themes.dart';
import 'app_typography.dart';
export '../design_system/design_system.dart';
export 'theme_colors.dart';

/// Fábrica central de temas claro y oscuro de BuenTiempo.
class AppTheme {
  static const String? fontSans = null;
  static const String? editorialSerif = null;
  static const List<String> iosFontFallbacks = AppTypography.iosFontFallbacks;
  static const List<String> editorialFallbacks = AppTypography.iosFontFallbacks;
  static const List<FontFeature> editorialFeatures =
      AppTypography.editorialFeatures;

  static const PageTransitionsTheme _iosPageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
      TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
    },
  );

  static ThemeData get lightTheme => _buildTheme(false);
  static ThemeData get darkTheme => _buildTheme(true);

  static ThemeData _buildTheme(bool isDark) {
    final bg = isDark ? AppColors.darkBackground : AppColors.background;
    final surf = isDark ? AppColors.darkSurface : AppColors.surface;
    final txt = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final txtSec =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final sep = isDark ? AppColors.darkBorder : AppColors.separator;
    final btnPrimary = isDark ? AppColors.accent : AppColors.primary;
    final textAccent =
        isDark ? AppColors.accentIndigoDark : AppColors.primary;

    return ThemeData(
      useMaterial3: true,
      pageTransitionsTheme: _iosPageTransitions,
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: isDark ? Brightness.dark : Brightness.light,
        primaryColor: textAccent,
        scaffoldBackgroundColor: bg,
        barBackgroundColor: bg,
      ),
      iconTheme: IconThemeData(color: txt),
      listTileTheme: ListTileThemeData(iconColor: txtSec, textColor: txt),
      brightness: isDark ? Brightness.dark : Brightness.light,
      fontFamilyFallback: editorialFallbacks,
      colorScheme: ColorScheme(
        brightness: isDark ? Brightness.dark : Brightness.light,
        primary: btnPrimary,
        onPrimary: Colors.white,
        secondary: isDark ? const Color(0xFF94A3B8) : const Color(0xFF334155),
        onSecondary: isDark ? const Color(0xFF07101E) : Colors.white,
        error: isDark ? AppColors.errorDark : AppColors.error,
        onError: Colors.white,
        surface: surf,
        onSurface: txt,
      ),
      scaffoldBackgroundColor: bg,
      canvasColor: surf,
      cardColor: surf,
      textTheme: AppTypography.buildTextTheme(isDark),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: txt),
        titleTextStyle: TextStyle(
          fontFamilyFallback: iosFontFallbacks,
          fontFeatures: editorialFeatures,
          color: txt,
          fontSize: 16.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.35,
        ),
        surfaceTintColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: btnPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DesignTokens.radiusButton),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
            fontFeatures: editorialFeatures,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: btnPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(DesignTokens.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DesignTokens.radiusButton),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.15,
            fontFeatures: editorialFeatures,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: textAccent),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: txt,
          minimumSize: const Size.fromHeight(DesignTokens.buttonHeight),
          side: BorderSide(color: sep, width: DesignTokens.borderWidth),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DesignTokens.radiusButton),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.15,
            fontFeatures: editorialFeatures,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DesignTokens.radiusButton),
          borderSide: BorderSide(color: sep, width: DesignTokens.borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DesignTokens.radiusButton),
          borderSide: BorderSide(color: sep, width: DesignTokens.borderWidth),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DesignTokens.radiusButton),
          borderSide: BorderSide(color: textAccent, width: 1.2),
        ),
        hintStyle: TextStyle(color: txtSec, fontSize: 13),
        labelStyle: TextStyle(color: txtSec, fontSize: 13),
      ),
      dividerTheme: DividerThemeData(
        color: sep,
        thickness: 0.5,
        space: 1,
      ),
      dialogTheme: AppComponentThemes.dialogTheme(isDark),
      progressIndicatorTheme: AppComponentThemes.progressIndicatorTheme(isDark),
      snackBarTheme: AppComponentThemes.snackBarTheme(isDark),
      tabBarTheme: AppComponentThemes.tabBarTheme(isDark),
      tooltipTheme: AppComponentThemes.tooltipTheme(isDark),
    );
  }
}
