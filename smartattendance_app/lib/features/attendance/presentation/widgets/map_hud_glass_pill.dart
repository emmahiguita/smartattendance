// ============================================================================
// ARCHIVO: map_hud_glass_pill.dart
// QUÉ HACE: Cápsula Liquid Glass reutilizable para HUD del mapa, botón de
//           icono HUD y estado vacío/carga de señal GPS.
// PARA QUÉ SIRVE: Desacopla primitivas visuales de `map_hud_controls.dart`.
// CÓMO FUNCIONA: Combina `ClipRRect` + `BackdropFilter(14px)` y borde fino.
// POR QUÉ: Cumple SRP y mantiene `map_hud_controls.dart` < 199 líneas físicas.
// ============================================================================

import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Cápsula translúcida Liquid Glass para controles flotantes sobre el mapa.
class MapHudGlassPill extends StatelessWidget {
  const MapHudGlassPill({
    super.key,
    required this.child,
    required this.isDark,
    this.color,
  });

  final Widget child;
  final bool isDark;
  final Color? color;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color ??
                  (isDark
                      ? const Color(0xFF0F172A).withValues(alpha: 0.86)
                      : Colors.white.withValues(alpha: 0.94)),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.16)
                    : Colors.black.withValues(alpha: 0.08),
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: child,
          ),
        ),
      );
}

/// Botón circular/píldora compacto para controles de zoom y centrado del mapa.
class MapHudIconButton extends StatelessWidget {
  const MapHudIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.isDark,
    required this.color,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool isDark;
  final Color color;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: MapHudGlassPill(
          isDark: isDark,
          child: Icon(icon, size: 15, color: color),
        ),
      );
}

/// Estado visual de espera o sin señal GPS sin spinner bloqueante infinito.
class MapEmptySignalState extends StatelessWidget {
  const MapEmptySignalState({
    super.key,
    required this.height,
    required this.isLoading,
    this.onRetry,
  });

  final double height;
  final bool isLoading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141C2B) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.cBorder, width: 0.8),
      ),
      child: Center(
        child: isLoading
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primary),
                ),
                const SizedBox(height: 8),
                Text(
                  'Obteniendo señal GPS del dispositivo…',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.cTextSecondary),
                ),
              ])
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(CupertinoIcons.location_slash_fill, size: 26, color: AppColors.systemOrange.withValues(alpha: 0.85)),
                const SizedBox(height: 6),
                Text(
                  'Señal GPS no disponible en este momento',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.cTextPrimary),
                ),
                if (onRetry != null)
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(CupertinoIcons.refresh, size: 15),
                    label: const Text('Activar y reintentar GPS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
              ]),
      ),
    );
  }
}
