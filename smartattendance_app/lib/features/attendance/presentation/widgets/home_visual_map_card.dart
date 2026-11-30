// ============================================================================
// ARCHIVO: home_visual_map_card.dart
// QUÉ HACE: Tarjeta de mapa miniatura en vivo para Inicio con cabecera de
//           estado GPS, botón de recarga/pantalla completa y visor 2D/3D.
// PARA QUÉ SIRVE: Coordina el estado del mapa (`MapController`, pulso sonar,
//                 estilo cartográfico y tráfico) sin distorsionar la altura.
// CÓMO FUNCIONA: Delega el lienzo cartográfico a `HomeVisualMapCanvas` y los
//                controles flotantes a `HomeMapOverlayControls`; libera sus
//                controladores en `dispose()`.
// POR QUÉ: Cumple SRP y el límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_theme.dart';
import 'explorable_map_dialog.dart';
import 'home_map_overlay_controls.dart';
import 'home_visual_map_canvas.dart';
import 'map_sonar_layer.dart';

/// Tarjeta de mapa miniatura en vivo con geocerca sonar para la pestaña Inicio.
class HomeVisualMapCard extends StatefulWidget {
  /// Crea el visor de mapa miniatura con altura adaptable.
  const HomeVisualMapCard({
    super.key,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.zoneLat,
    this.zoneLng,
    this.zoneRadius,
    this.zoneName,
    this.isInsideZone,
    this.distanceMeters,
    this.onRefresh,
    this.mapHeight = 160.0,
  });

  final double? latitude, longitude, accuracy;
  final double? zoneLat, zoneLng, zoneRadius, distanceMeters;
  final double mapHeight;
  final String? zoneName;
  final bool? isInsideZone;
  final VoidCallback? onRefresh;

  @override
  State<HomeVisualMapCard> createState() => _HomeVisualMapCardState();
}

class _HomeVisualMapCardState extends State<HomeVisualMapCard>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  late final AnimationController _pulseController;
  MapCartoStyle? _manualStyle;
  double _cameraPitch = 0.0;
  bool _trafficEnabled = true;

  String get _pitchLabel =>
      _cameraPitch >= 40 ? '3D 60°' : (_cameraPitch >= 20 ? '35°' : '2D');

  void _cyclePitch() {
    HapticFeedback.selectionClick();
    setState(() => _cameraPitch =
        _cameraPitch == 0.0 ? 24.0 : (_cameraPitch < 40.0 ? 42.0 : 0.0));
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant HomeVisualMapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.latitude != null &&
        widget.longitude != null &&
        (oldWidget.latitude != widget.latitude ||
            oldWidget.longitude != widget.longitude)) {
      final pt = LatLng(widget.latitude!, widget.longitude!);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        try {
          _mapController.move(pt, _mapController.camera.zoom);
        } catch (_) {}
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final style = _manualStyle ?? (isDark ? MapCartoStyle.dark : MapCartoStyle.streets);
    final userPt = widget.latitude != null && widget.longitude != null
        ? LatLng(widget.latitude!, widget.longitude!)
        : null;
    final zonePt = widget.zoneLat != null && widget.zoneLng != null
        ? LatLng(widget.zoneLat!, widget.zoneLng!)
        : null;
    final center = userPt ?? zonePt ?? const LatLng(4.8333, -75.6833);

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeMapCardHeader(
            statusLabel: buildHomeMapStatusLabel(
              userPoint: userPt,
              zonePoint: zonePt,
              isInsideZone: widget.isInsideZone == true,
              zoneName: widget.zoneName,
              distanceMeters: widget.distanceMeters,
            ),
            isDark: isDark,
            onRefresh: widget.onRefresh,
            onExpand: () => ExplorableMapDialog.show(
              context,
              latitude: center.latitude,
              longitude: center.longitude,
              accuracy: widget.accuracy,
              zoneLat: widget.zoneLat,
              zoneLng: widget.zoneLng,
              zoneRadius: widget.zoneRadius,
              zoneName: widget.zoneName,
              initialStyle: style,
            ),
          ),
          const SizedBox(height: 6),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: (isDark ? Colors.black : const Color(0xFF0F172A))
                      .withValues(alpha: isDark ? 0.45 : 0.10),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: widget.mapHeight,
                child: Stack(fit: StackFit.expand, children: [
                  HomeVisualMapCanvas(
                    mapController: _mapController, pulseAnimation: _pulseController,
                    center: center, userPoint: userPt, zonePoint: zonePt,
                    style: style, cameraPitch: _cameraPitch,
                    trafficEnabled: _trafficEnabled, isInsideZone: widget.isInsideZone == true,
                    zoneRadius: widget.zoneRadius, zoneName: widget.zoneName, accuracy: widget.accuracy,
                  ),
                  Positioned(
                    top: 6, left: 6, right: 6,
                    child: HomeMapOverlayControls(
                      pitchLabel: _pitchLabel, is3dActive: _cameraPitch > 0,
                      style: style, trafficEnabled: _trafficEnabled, isDark: isDark,
                      onCyclePitch: _cyclePitch,
                      onCycleStyle: () { HapticFeedback.selectionClick(); setState(() => _manualStyle = style.next); },
                      onToggleTraffic: () { HapticFeedback.selectionClick(); setState(() => _trafficEnabled = !_trafficEnabled); },
                      onCenter: () { HapticFeedback.selectionClick(); try { _mapController.move(center, 16.6); } catch (_) {} },
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
