// ============================================================================
// ARCHIVO: location_address_map_preview.dart
// QUÉ HACE: Renderiza el visor cartográfico interactivo con geocerca circular,
//           marcador de sede y píldora de coordenadas para selección táctil.
// PARA QUÉ SIRVE: Desacopla el mapa visual del controlador de geocodificación
//                 en `location_address_map_picker.dart` cumpliendo SRP (< 199 lín).
// CÓMO FUNCIONA: Envuelve `FlutterMap` en `ClipRRect`, escucha `onTap` y
//                notifica el punto tocado al padre sin acoplar servicios.
// POR QUÉ: Evita archivos monolíticos y garantiza alto contraste en ambos temas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../features/attendance/presentation/widgets/map_carto_style.dart';

/// Visor de mapa interactivo para fijar ubicación y radio de geocerca.
class LocationAddressMapPreview extends StatelessWidget {
  const LocationAddressMapPreview({
    super.key,
    required this.mapController,
    required this.point,
    required this.radiusMeters,
    required this.mapHeight,
    required this.onTapPoint,
  });

  final MapController mapController;
  final LatLng point;
  final double radiusMeters;
  final double mapHeight;
  final ValueChanged<LatLng> onTapPoint;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: mapHeight,
        child: Stack(
          children: [
            FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: point,
                initialZoom: 16.0,
                onTap: (_, tappedPt) => onTapPoint(tappedPt),
              ),
              children: [
                const MapBaseTileLayer(style: MapCartoStyle.streets),
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: point,
                      useRadiusInMeter: true,
                      radius: radiusMeters,
                      color: AppColors.primary.withValues(alpha: 0.18),
                      borderColor: AppColors.primary,
                      borderStrokeWidth: 2,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: point,
                      width: 38,
                      height: 38,
                      child: const Icon(
                        CupertinoIcons.location_solid,
                        color: AppColors.primary,
                        size: 30,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              bottom: 6,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF07101E).withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)} (Toca para mover)',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
