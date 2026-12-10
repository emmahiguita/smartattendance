// ============================================================================
// ARCHIVO: map_tab_overlays.dart
// QUÉ HACE: Posiciona los overlays HUD superior e inferior sobre el mapa 3D
//           respetando orientación horizontal y despeje seguro del dock.
// PARA QUÉ SIRVE: Desacopla la composición visual de `map_tab_screen.dart`.
// CÓMO FUNCIONA: Usa `HomeNavigationBar.dockClearance` para evitar que los
//                controles de zoom/centrado queden bajo el dock flotante.
// POR QUÉ: Cumple SRP y mantiene `map_tab_screen.dart` < 199 líneas físicas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import '../../../../core/location/osrm_routing_service.dart';
import '../../../../core/location/traffic_provider.dart';
import '../../../../core/location/weather_service.dart';
import '../controllers/map_realtime_tracker.dart';
import '../widgets/home_navigation_bar.dart';
import '../widgets/map_hud_controls.dart';
import '../widgets/map_sonar_layer.dart';
import '../widgets/map_telemetry_hud.dart';

/// Capas HUD superior e inferior superpuestas al visor cartográfico.
class MapTabOverlays extends StatelessWidget {
  const MapTabOverlays({
    super.key,
    required this.isLandscape,
    required this.tracker,
    required this.style,
    required this.cameraPitch,
    required this.pitchLabel,
    required this.onToggle3D,
    required this.onCycleStyle,
    required this.trafficEnabled,
    required this.onToggleTraffic,
    required this.trafficFlow,
    required this.weatherData,
    required this.weatherRadarEnabled,
    required this.onToggleWeatherRadar,
    required this.isStrictAdmin,
    required this.onOpenZoneManager,
    required this.onOpenZonePicker,
    required this.activeRoute,
    required this.loadingRoute,
    required this.onComputeRoute,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onRecenter,
  });

  final bool isLandscape, trafficEnabled, weatherRadarEnabled, isStrictAdmin, loadingRoute;
  final MapRealtimeTracker tracker;
  final MapCartoStyle style;
  final double cameraPitch;
  final String pitchLabel;
  final TrafficFlowInfo? trafficFlow;
  final RealtimeWeatherData? weatherData;
  final RoadRouteResult? activeRoute;
  final VoidCallback onToggle3D, onCycleStyle, onToggleTraffic, onToggleWeatherRadar;
  final VoidCallback onOpenZoneManager, onOpenZonePicker, onZoomIn, onZoomOut, onRecenter;
  final VoidCallback? onComputeRoute;

  @override
  Widget build(BuildContext context) {
    final bottomOffset = (HomeNavigationBar.dockClearance(context) - 34)
        .clamp(78.0, 140.0);
    return Stack(
      children: [
        Positioned(
          top: 12,
          left: 14,
          right: isLandscape ? null : 14,
          width: isLandscape ? 280 : null,
          child: MapTelemetryHud(
            tracker: tracker,
            currentStyle: style,
            is3DMode: cameraPitch > 0,
            pitchLabel: pitchLabel,
            onToggle3D: onToggle3D,
            onCycleStyle: onCycleStyle,
            trafficEnabled: trafficEnabled,
            onToggleTraffic: onToggleTraffic,
            trafficInfo: trafficFlow?.congestionLabel,
            weather: weatherData,
            weatherRadarEnabled: weatherRadarEnabled,
            onToggleWeatherRadar: onToggleWeatherRadar,
            isStrictAdmin: isStrictAdmin,
            onOpenZoneManager: onOpenZoneManager,
            onSelectZoneModal: onOpenZonePicker,
            activeRoute: activeRoute,
            loadingRoute: loadingRoute,
            onComputeRoute: onComputeRoute,
          ),
        ),
        Positioned(
          bottom: isLandscape ? MediaQuery.paddingOf(context).bottom + 76 : bottomOffset,
          left: 14,
          right: 14,
          child: MapBottomHudBar(
            expandLabel: tracker.followUser ? 'Siguiendo en vivo' : 'Foco libre',
            expandIcon: tracker.followUser ? CupertinoIcons.location_north_fill : CupertinoIcons.location,
            isFollowing: tracker.followUser,
            onExpand: tracker.toggleFollowUser,
            onZoomIn: onZoomIn,
            onZoomOut: onZoomOut,
            onRecenter: onRecenter,
          ),
        ),
      ],
    );
  }
}
