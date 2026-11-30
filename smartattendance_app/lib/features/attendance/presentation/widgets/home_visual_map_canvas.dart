// ============================================================================
// ARCHIVO: home_visual_map_canvas.dart
// QUÉ HACE: Renderiza el lienzo interactivo `FlutterMap` con proyección 2D
//           nítida por defecto (o inclinación 35°/3D opcional), capa de tráfico,
//           polilínea a sede, geocerca sonar y marcador de usuario.
// PARA QUÉ SIRVE: Desacopla las capas cartográficas de `home_visual_map_card.dart`.
// CÓMO FUNCIONA: Aplica `Transform` solo cuando `cameraPitch > 0` para evitar
//                distorsión innecesaria en el mapa miniatura de Inicio.
// POR QUÉ: Cumple SRP y límite estricto < 199 líneas físicas.
// ============================================================================

import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_colors.dart';
import 'map_sonar_layer.dart';
import 'map_traffic_overlay.dart';

/// Construye el subtítulo de estado GPS y distancia respecto a la geocerca.
String buildHomeMapStatusLabel({
  required LatLng? userPoint,
  required LatLng? zonePoint,
  required bool isInsideZone,
  String? zoneName,
  double? distanceMeters,
}) {
  final distTxt = distanceMeters != null
      ? (distanceMeters >= 1000
          ? ' · ${(distanceMeters / 1000).toStringAsFixed(1)} km'
          : ' · ${distanceMeters.round()} m')
      : '';
  if (userPoint == null) {
    return zonePoint != null
        ? 'Sede: ${zoneName ?? 'Asignada'}'
        : 'Ubicación GPS en espera';
  }
  if (zonePoint == null) return 'GPS activo · Sin geocerca asignada';
  return '${isInsideZone ? 'Dentro' : 'Fuera'} de geocerca · ${zoneName ?? 'Sede'}$distTxt';
}

/// Cabecera compacta del mapa miniatura con estado GPS, recarga y expansión.
class HomeMapCardHeader extends StatelessWidget {
  /// Crea la cabecera de estado GPS sobre el mapa miniatura.
  const HomeMapCardHeader({
    super.key,
    required this.statusLabel,
    required this.isDark,
    required this.onExpand,
    this.onRefresh,
  });

  final String statusLabel;
  final bool isDark;
  final VoidCallback onExpand;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final fg = isDark ? Colors.white : const Color(0xFF0F172A);
    final subFg = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155);
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Ubicación y Geocerca en Vivo',
              style: TextStyle(fontSize: 13.0, fontWeight: FontWeight.w800, letterSpacing: -0.2, color: fg)),
          Text(statusLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w500, color: subFg)),
        ]),
      ),
      IconButton(
        tooltip: 'Actualizar ubicación',
        visualDensity: VisualDensity.compact,
        onPressed: onRefresh,
        icon: Icon(CupertinoIcons.refresh, size: 16, color: fg),
      ),
      IconButton(
        tooltip: 'Ampliar mapa',
        visualDensity: VisualDensity.compact,
        onPressed: onExpand,
        icon: Icon(CupertinoIcons.fullscreen, size: 16, color: fg),
      ),
    ]);
  }
}

/// Lienzo cartográfico en vivo con geocerca sonar y proyección 2D/3D opcional.
class HomeVisualMapCanvas extends StatelessWidget {
  /// Crea el lienzo de mapa miniatura para Inicio.
  const HomeVisualMapCanvas({
    super.key,
    required this.mapController,
    required this.pulseAnimation,
    required this.center,
    required this.style,
    required this.cameraPitch,
    required this.trafficEnabled,
    required this.isInsideZone,
    this.userPoint,
    this.zonePoint,
    this.zoneRadius,
    this.zoneName,
    this.accuracy,
  });

  final MapController mapController;
  final Animation<double> pulseAnimation;
  final LatLng center;
  final LatLng? userPoint, zonePoint;
  final MapCartoStyle style;
  final double cameraPitch;
  final double? zoneRadius, accuracy;
  final bool trafficEnabled, isInsideZone;
  final String? zoneName;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: cameraPitch),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (_, pitch, child) {
        if (pitch == 0.0) return child!;
        final rad = (pitch * math.pi / 180.0) * 0.55;
        final s = 1.0 + (pitch / 42.0) * 0.14;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0009)
            ..rotateX(-rad)
            ..scaleByDouble(s, s, 1.0, 1.0),
          child: child,
        );
      },
      child: FlutterMap(
        mapController: mapController,
        options: MapOptions(
          initialCenter: center,
          initialZoom: 16.5,
          minZoom: 4.0,
          maxZoom: 20.0,
        ),
        children: [
          MapBaseTileLayer(style: style),
          MapTrafficOverlay(enabled: trafficEnabled),
          if (userPoint != null && zonePoint != null)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: [userPoint!, zonePoint!],
                  strokeWidth: 2.6,
                  color: isInsideZone
                      ? AppColors.successDark
                      : const Color(0xFF007AFF),
                ),
              ],
            ),
          if (zonePoint != null)
            MapSonarCircleLayer(
              point: zonePoint!,
              pulseAnimation: pulseAnimation,
              zoneRadiusMeters: zoneRadius ?? 80.0,
              isInside: isInsideZone,
              zoneName: zoneName,
            ),
          if (userPoint != null)
            MapUserLocationMarkerLayer(
              point: userPoint!,
              hasFix: true,
              accuracyMeters: accuracy ?? 12.0,
              isInside: isInsideZone,
              pulseAnimation: pulseAnimation,
              userLabel: 'Tu ubicación',
            ),
        ],
      ),
    );
  }
}
