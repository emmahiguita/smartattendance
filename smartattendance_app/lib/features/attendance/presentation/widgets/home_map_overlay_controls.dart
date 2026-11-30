// ============================================================================
// ARCHIVO: home_map_overlay_controls.dart
// QUÉ HACE: Renderiza la barra superior flotante del mapa miniatura de Inicio
//           con controles de inclinación (2D/35°/3D), estilo cartográfico,
//           tráfico en vivo y botón de centrado.
// PARA QUÉ SIRVE: Desacopla los controles flotantes de `home_visual_map_card.dart`
//                 evitando desbordamientos horizontales en pantallas angostas.
// CÓMO FUNCIONA: Envuelve las píldoras compactas en un `SingleChildScrollView`
//                horizontal con alto contraste en modo claro y modo oscuro.
// POR QUÉ: Cumple SRP, límite estricto < 199 líneas y cero overflow lateral.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'map_sonar_layer.dart';

/// Barra de controles flotantes sobre el visor de mapa miniatura en Inicio.
class HomeMapOverlayControls extends StatelessWidget {
  /// Crea la barra de controles del mapa miniatura.
  const HomeMapOverlayControls({
    super.key,
    required this.pitchLabel,
    required this.is3dActive,
    required this.style,
    required this.trafficEnabled,
    required this.isDark,
    required this.onCyclePitch,
    required this.onCycleStyle,
    required this.onToggleTraffic,
    required this.onCenter,
  });

  final String pitchLabel;
  final bool is3dActive, trafficEnabled, isDark;
  final MapCartoStyle style;
  final VoidCallback onCyclePitch, onCycleStyle, onToggleTraffic, onCenter;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _MiniPlaneButton(
                  label: pitchLabel,
                  icon: is3dActive
                      ? CupertinoIcons.cube_fill
                      : CupertinoIcons.view_2d,
                  active: is3dActive,
                  activeColor: const Color(0xFF007782),
                  isDark: isDark,
                  onTap: onCyclePitch,
                ),
                const SizedBox(width: 5),
                _MiniPlaneButton(
                  label: style.label,
                  icon: style.icon,
                  active: style != MapCartoStyle.streets,
                  activeColor: const Color(0xFF0284C7),
                  isDark: isDark,
                  onTap: onCycleStyle,
                ),
                const SizedBox(width: 5),
                _MiniPlaneButton(
                  label: 'Tráfico',
                  icon: CupertinoIcons.car_detailed,
                  active: trafficEnabled,
                  activeColor: const Color(0xFF047857),
                  isDark: isDark,
                  onTap: onToggleTraffic,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        _MiniPlaneButton(
          label: 'Centrar',
          icon: CupertinoIcons.location_fill,
          active: false,
          activeColor: const Color(0xFF007AFF),
          isDark: isDark,
          onTap: onCenter,
        ),
      ],
    );
  }
}

/// Botón píldora compacto para acciones rápidas sobre el mapa miniatura.
class _MiniPlaneButton extends StatelessWidget {
  const _MiniPlaneButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active, isDark;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = active
        ? Colors.white
        : (isDark ? Colors.white : const Color(0xFF0F172A));
    final bg = active
        ? activeColor
        : (isDark
            ? const Color(0xFF0F172A).withValues(alpha: 0.90)
            : Colors.white.withValues(alpha: 0.95));

    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 11.5, color: fg),
              const SizedBox(width: 3.5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.2,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
