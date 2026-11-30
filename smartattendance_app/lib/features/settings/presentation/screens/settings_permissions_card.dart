// ============================================================================
// ARCHIVO: settings_permissions_card.dart
// QUÉ HACE: Tarjeta iOS Liquid Glass para auditoría y solicitud de permisos
//           reales del SO (Cámara biométrica y Ubicación GPS/geocerca).
// PARA QUÉ SIRVE: Consolida los permisos de hardware en dos filas claras sin
//                 duplicar controles de localización ni botones pequeños.
// CÓMO FUNCIONA: Consulta `LocationService` y `MobileScannerController`,
//                mostrando el estado real y abriendo ajustes del SO si falta.
// POR QUÉ: Elimina redundancia entre GPS y servicio de ubicación (< 199 lín.).
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import 'settings_widgets.dart';

/// Tarjeta consolidada de permisos reales de Cámara y Ubicación GPS.
class SettingsPermissionsCard extends StatefulWidget {
  const SettingsPermissionsCard({super.key});

  @override
  State<SettingsPermissionsCard> createState() => _SettingsPermissionsCardState();
}

class _SettingsPermissionsCardState extends State<SettingsPermissionsCard> {
  static const _location = LocationService();
  bool _cameraOk = false;
  bool _checkingCamera = false;
  bool _locationOk = false;
  bool _locationService = false;

  @override
  void initState() {
    super.initState();
    _refreshPermissions();
  }

  /// Consulta permisos y estado del sensor GPS en el sistema operativo.
  Future<void> _refreshPermissions() async {
    final status = await _location.checkStatus();
    if (!mounted) return;
    setState(() {
      _locationOk = status.permissionGranted;
      _locationService = status.serviceEnabled;
    });
  }

  /// Verifica el acceso real a la cámara garantizando `dispose()` en `finally`.
  Future<void> _checkCamera() async {
    if (_checkingCamera) return;
    setState(() => _checkingCamera = true);
    bool cam = false;
    MobileScannerController? ctrl;
    try {
      ctrl = MobileScannerController();
      await ctrl.start();
      cam = true;
      await ctrl.stop();
    } catch (_) {
      // Permiso denegado o cámara ocupada por el sistema.
    } finally {
      try {
        await ctrl?.dispose();
      } catch (_) {}
    }
    if (mounted) setState(() => (_cameraOk = cam, _checkingCamera = false));
  }

  /// Solicita permiso de ubicación o abre ajustes del SO si está bloqueado/apagado.
  Future<void> _handleLocationTap() async {
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }
      if (p == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
      } else if (!_locationService) {
        await Geolocator.openLocationSettings();
      }
      await _refreshPermissions();
    } catch (_) {}
  }

  Widget _statusPill(bool ok, String okLabel, String warnLabel) => Text(
        ok ? okLabel : warnLabel,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: ok ? AppColors.systemGreen : AppColors.systemOrange,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final gpsReady = _locationOk && _locationService;
    final gpsSubtitle = !_locationOk
        ? 'Permiso requerido para geocerca'
        : (_locationService
            ? 'Permiso y sensor GPS activos'
            : 'Sensor GPS apagado — toca para activar');

    return SettingsGroupCard(
      children: [
        SettingItemRow(
          icon: CupertinoIcons.camera_fill,
          accentColor: const Color(0xFF007AFF),
          title: 'Cámara',
          subtitle: _cameraOk ? 'Lista para captura biométrica' : 'Toca para verificar acceso',
          trailing: _checkingCamera
              ? const CupertinoActivityIndicator()
              : _statusPill(_cameraOk, 'Concedido', 'Verificar'),
          onTap: _checkCamera,
        ),
        const SettingsGroupDivider(),
        SettingItemRow(
          icon: CupertinoIcons.location_fill,
          accentColor: const Color(0xFF34C759),
          title: 'Ubicación GPS',
          subtitle: gpsSubtitle,
          trailing: _statusPill(gpsReady, 'Activo', _locationOk ? 'Sensor off' : 'Requerido'),
          onTap: _handleLocationTap,
        ),
      ],
    );
  }
}
