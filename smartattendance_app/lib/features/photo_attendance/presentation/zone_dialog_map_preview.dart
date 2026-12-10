// ============================================================================
// ARCHIVO: zone_dialog_map_preview.dart
// QUÉ HACE: Visor cartográfico interactivo para `ZoneDialog` con círculo de
//           geocerca, marcador, selector de plano y controles de zoom.
// PARA QUÉ SIRVE: Desacopla el mapa embebido de `zone_dialog.dart`.
// CÓMO FUNCIONA: Renderiza `FlutterMap` con `MapBaseTileLayer` y responde a
//                toques para reubicar la geocerca en tiempo real.
// POR QUÉ: Cumple SRP y mantiene `zone_dialog.dart` < 199 líneas físicas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_theme.dart';
import '../../attendance/presentation/widgets/map_carto_style.dart';

/// Visor de mapa embebido para configurar coordenadas y radio de geocerca.
class ZoneDialogMapPreview extends StatelessWidget {
  const ZoneDialogMapPreview({
    super.key,
    required this.mapController,
    required this.point,
    required this.visualRadius,
    required this.style,
    this.pointSelected = true,
    required this.onTapPoint,
    required this.onCycleStyle,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  final MapController mapController;
  final LatLng point;
  final double visualRadius;
  final MapCartoStyle style;
  final bool pointSelected;
  final ValueChanged<LatLng> onTapPoint;
  final VoidCallback onCycleStyle, onZoomIn, onZoomOut;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 185,
        child: Stack(children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: point,
              initialZoom: 16.2,
              minZoom: 4.0,
              maxZoom: 20.0,
              onTap: (_, pt) => onTapPoint(pt),
            ),
            children: [
              MapBaseTileLayer(style: style),
              if (pointSelected)
                CircleLayer(circles: [
                  CircleMarker(
                    point: point,
                    useRadiusInMeter: true,
                    radius: visualRadius,
                    color: const Color(0xFF007AFF).withValues(alpha: 0.18),
                    borderColor: const Color(0xFF007AFF),
                    borderStrokeWidth: 2,
                  ),
                ]),
              if (pointSelected)
                MarkerLayer(markers: [
                  Marker(
                    point: point,
                    width: 38,
                    height: 38,
                    child: const Icon(CupertinoIcons.location_solid, color: Color(0xFF007AFF), size: 30),
                  ),
                ]),
            ],
          ),
          Positioned(
            top: 8,
            left: 8,
            child: GestureDetector(
              onTap: onCycleStyle,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A).withValues(alpha: 0.88) : Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(style.icon, size: 12, color: const Color(0xFF007AFF)),
                  const SizedBox(width: 4),
                  Text(style.label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: context.cTextPrimary)),
                ]),
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              _zoomChip(context, CupertinoIcons.minus, onZoomOut),
              const SizedBox(width: 5),
              _zoomChip(context, CupertinoIcons.plus, onZoomIn),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _zoomChip(BuildContext context, IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: context.isDark ? const Color(0xFF0F172A).withValues(alpha: 0.88) : Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 14, color: context.cTextPrimary),
        ),
      );
}
