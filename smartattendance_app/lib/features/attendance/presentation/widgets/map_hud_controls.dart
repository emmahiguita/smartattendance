// ============================================================================
// ARCHIVO: map_hud_controls.dart
// QUÉ HACE: Controles superpuestos superior (`MapTopHudBar`) e inferior
//           (`MapBottomHudBar`) para el visor cartográfico GPS.
// PARA QUÉ SIRVE: Expone perspectiva 3D/35°/2D, estilo, tráfico, zoom y foco.
// CÓMO FUNCIONA: Compone `MapHudGlassPill` y `MapHudIconButton` sin bloquear
//                gestos sobre el mapa subyacente.
// POR QUÉ: Cumple SRP y límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import 'map_hud_glass_pill.dart';
import 'map_sonar_layer.dart';

export 'map_hud_glass_pill.dart' show MapEmptySignalState;

/// Barra superior HUD con coordenadas GPS, perspectiva 3D, estilo y tráfico.
class MapTopHudBar extends StatelessWidget {
  const MapTopHudBar({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.hasFix,
    required this.selectedStyle,
    required this.onCycleStyle,
    this.pitchLabel = '3D 60°',
    this.is3DActive = true,
    this.onTogglePitch,
    this.trafficEnabled = false,
    this.onToggleTraffic,
  });

  final double latitude, longitude;
  final bool hasFix, is3DActive, trafficEnabled;
  final MapCartoStyle selectedStyle;
  final String pitchLabel;
  final VoidCallback onCycleStyle;
  final VoidCallback? onTogglePitch, onToggleTraffic;

  Widget _chip({
    required IconData icon,
    required String label,
    required bool active,
    required Color activeColor,
    required bool isDark,
    required Color fg,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: MapHudGlassPill(
          isDark: isDark,
          color: active ? activeColor : null,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 12.5, color: active ? Colors.white : fg),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: active ? Colors.white : fg),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final fg = isDark ? Colors.white : const Color(0xFF0F172A);
    final dotColor = hasFix ? const Color(0xFF16A34A) : AppColors.systemOrange;
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Flexible(
        child: MapHudGlassPill(
          isDark: isDark,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                hasFix ? '${latitude.toStringAsFixed(4)}°, ${longitude.toStringAsFixed(4)}°' : 'Sin GPS',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg),
              ),
            ),
          ]),
        ),
      ),
      const SizedBox(width: 6),
      Row(mainAxisSize: MainAxisSize.min, children: [
        if (onTogglePitch != null) ...[
          _chip(
            icon: is3DActive ? CupertinoIcons.cube_fill : CupertinoIcons.view_2d,
            label: pitchLabel,
            active: is3DActive,
            activeColor: const Color(0xFF007782),
            isDark: isDark,
            fg: fg,
            onTap: onTogglePitch!,
          ),
          const SizedBox(width: 6),
        ],
        _chip(
          icon: selectedStyle.icon,
          label: selectedStyle.label,
          active: selectedStyle != MapCartoStyle.streets,
          activeColor: const Color(0xFF0284C7),
          isDark: isDark,
          fg: fg,
          onTap: onCycleStyle,
        ),
        if (onToggleTraffic != null) ...[
          const SizedBox(width: 6),
          _chip(
            icon: CupertinoIcons.car_detailed,
            label: 'Tráfico',
            active: trafficEnabled,
            activeColor: const Color(0xFF047857),
            isDark: isDark,
            fg: fg,
            onTap: onToggleTraffic!,
          ),
        ],
      ]),
    ]);
  }
}

/// Barra inferior HUD con modo seguimiento, zoom +/- y recentrado GPS.
class MapBottomHudBar extends StatelessWidget {
  const MapBottomHudBar({
    super.key,
    required this.onExpand,
    required this.onZoomOut,
    required this.onZoomIn,
    required this.onRecenter,
    this.expandLabel = 'Ampliar mapa',
    this.expandIcon = CupertinoIcons.fullscreen,
    this.isFollowing = true,
  });

  final VoidCallback onExpand, onZoomOut, onZoomIn, onRecenter;
  final String expandLabel;
  final IconData expandIcon;
  final bool isFollowing;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final fg = isDark ? Colors.white : const Color(0xFF0F172A);
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      GestureDetector(
        onTap: onExpand,
        child: MapHudGlassPill(
          isDark: isDark,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(expandIcon, size: 13.5, color: isFollowing ? const Color(0xFF007782) : fg),
            const SizedBox(width: 5),
            Text(expandLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
          ]),
        ),
      ),
      Row(mainAxisSize: MainAxisSize.min, children: [
        MapHudIconButton(icon: CupertinoIcons.minus, isDark: isDark, color: fg, onTap: onZoomOut),
        const SizedBox(width: 6),
        MapHudIconButton(icon: CupertinoIcons.plus, isDark: isDark, color: fg, onTap: onZoomIn),
        const SizedBox(width: 6),
        MapHudIconButton(
          icon: isFollowing ? CupertinoIcons.location_fill : CupertinoIcons.location,
          isDark: isDark,
          color: isFollowing ? const Color(0xFF0284C7) : fg,
          onTap: onRecenter,
        ),
      ]),
    ]);
  }
}
