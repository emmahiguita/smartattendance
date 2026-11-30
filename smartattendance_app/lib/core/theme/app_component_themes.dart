// ============================================================================
// ARCHIVO: app_component_themes.dart
// QUÉ HACE: Define de forma universal los temas Material 3 para Dialogs,
//           Progress Indicators, SnackBars, Tabs y Tooltips en Claro y Oscuro.
// CÓMO FUNCIONA: Expone fábricas puras (`dialogTheme`, `progressIndicatorTheme`,
//                `snackBarTheme`, `tabBarTheme`, `tooltipTheme`) que consumen
//                `AppColors` y `AppTypography` para garantizar contraste AA/AAA.
// POR QUÉ: Mantiene `app_theme.dart` por debajo de 200 líneas (SRP) y aplica
//          Material 3 de forma homogénea a toda la app sin repetir estilos.
// ============================================================================

import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

/// Fábrica central de temas Material 3 para componentes de feedback y navegación.
abstract final class AppComponentThemes {
  static const Color _darkDialogSurface = Color(0xFF13233B);
  static const Color _lightInverseSurface = Color(0xFF0F172A);
  static const Color _darkInverseSurface = Color(0xFFEAF0F8);

  // QUÉ HACE: Construye el tema global M3 para `AlertDialog` y `Dialog`.
  // CÓMO: Aplica radio M3 de 28dp, superficie elevada y tipografía legible.
  // POR QUÉ: Unifica todos los diálogos sin repetir `shape` ni colores por vista.
  static DialogThemeData dialogTheme(bool isDark) {
    final txt = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final txtSec =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final accent = isDark ? AppColors.accentIndigoDark : AppColors.primary;

    return DialogThemeData(
      backgroundColor: isDark ? _darkDialogSurface : AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
      iconColor: accent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.separator,
          width: DesignTokens.borderWidth,
        ),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
      titleTextStyle: TextStyle(
        fontFamilyFallback: AppTypography.iosFontFallbacks,
        fontFeatures: AppTypography.editorialFeatures,
        color: txt,
        fontSize: 19,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
      ),
      contentTextStyle: TextStyle(
        fontFamilyFallback: AppTypography.iosFontFallbacks,
        color: txtSec,
        fontSize: 14,
        height: 1.45,
      ),
    );
  }

  // QUÉ HACE: Construye el tema global M3 para indicadores de carga circulares y lineales.
  // CÓMO: Activa la especificación M3 moderna (`year2023: false`), puntas redondeadas y pistas visibles.
  // POR QUÉ: Evita spinners inconsistentes y da feedback de progreso claro en claro y oscuro.
  static ProgressIndicatorThemeData progressIndicatorTheme(bool isDark) {
    final accent = isDark ? AppColors.accentIndigoDark : AppColors.primary;
    final track = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.primary.withValues(alpha: 0.14);

    return ProgressIndicatorThemeData(
      // ignore: deprecated_member_use
      year2023: false,
      color: accent,
      linearTrackColor: track,
      circularTrackColor: track,
      linearMinHeight: 4,
      borderRadius: BorderRadius.circular(DesignTokens.radiusPill),
      strokeCap: StrokeCap.round,
      refreshBackgroundColor: isDark ? _darkDialogSurface : AppColors.surface,
    );
  }

  // QUÉ HACE: Construye el tema global M3 para `SnackBar` flotante.
  // CÓMO: Usa `inverseSurface` de alto contraste, radio 12dp y `SnackBarBehavior.floating`.
  // POR QUÉ: Evita que los avisos queden pegados al borde inferior o tapen la navegación.
  static SnackBarThemeData snackBarTheme(bool isDark) {
    final bg = isDark ? _darkInverseSurface : _lightInverseSurface;
    final fg = isDark ? AppColors.textPrimary : Colors.white;
    final action = isDark ? AppColors.primary : AppColors.accentIndigoDark;

    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: bg,
      elevation: 4,
      dismissDirection: DismissDirection.horizontal,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DesignTokens.radiusMedium),
      ),
      contentTextStyle: TextStyle(
        fontFamilyFallback: AppTypography.iosFontFallbacks,
        color: fg,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        height: 1.35,
      ),
      actionTextColor: action,
      closeIconColor: fg.withValues(alpha: 0.8),
    );
  }

  // QUÉ HACE: Construye el tema global M3 para `TabBar` (Primary & Secondary Tabs).
  // CÓMO: Configura indicador ajustado a etiqueta, contraste AAA y divisor sutil.
  // POR QUÉ: Garantiza pestañas coherentes con Material 3 en cualquier pantalla que use `TabBar`.
  static TabBarThemeData tabBarTheme(bool isDark) {
    final active = isDark ? AppColors.accentIndigoDark : AppColors.primary;
    final inactive =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final divider = isDark ? AppColors.darkBorder : AppColors.separator;

    return TabBarThemeData(
      labelColor: active,
      unselectedLabelColor: inactive,
      indicatorColor: active,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: divider,
      dividerHeight: 1,
      splashBorderRadius: BorderRadius.circular(DesignTokens.radiusSmall),
      overlayColor: WidgetStatePropertyAll(active.withValues(alpha: 0.08)),
      labelStyle: const TextStyle(
        fontFamilyFallback: AppTypography.iosFontFallbacks,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      unselectedLabelStyle: const TextStyle(
        fontFamilyFallback: AppTypography.iosFontFallbacks,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.1,
      ),
    );
  }

  // QUÉ HACE: Construye el tema global M3 para `Tooltip` (Plain Tooltips).
  // CÓMO: Aplica contenedor `inverseSurface`, radio 8dp, padding táctil y tiempos estándar.
  // POR QUÉ: Mejora accesibilidad y claridad de iconos/acciones en móvil y escritorio.
  static TooltipThemeData tooltipTheme(bool isDark) {
    final bg = isDark ? _darkInverseSurface : _lightInverseSurface;
    final fg = isDark ? AppColors.textPrimary : Colors.white;

    return TooltipThemeData(
      preferBelow: true,
      verticalOffset: 16,
      waitDuration: const Duration(milliseconds: 450),
      showDuration: const Duration(seconds: 2),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DesignTokens.radiusSmall),
      ),
      textStyle: TextStyle(
        fontFamilyFallback: AppTypography.iosFontFallbacks,
        color: fg,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        height: 1.3,
      ),
    );
  }
}
