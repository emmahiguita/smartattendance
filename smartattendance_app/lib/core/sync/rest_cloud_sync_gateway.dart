// ============================================================================
// ARCHIVO: rest_cloud_sync_gateway.dart
// QUÉ HACE: Implementación por defecto de `CloudSyncGateway` sobre HTTP/REST
//           usando el cliente `Dio` y la URL configurada en `AppConfig`.
// CÓMO FUNCIONA: Envía lotes y entidades hacia los endpoints `/attendance/sync`
//                y `/sync/*`, degradando con seguridad a `CloudSyncResult.offline`
//                si el servidor no responde o no está desplegado.
// POR QUÉ: Mantiene la app 100% operativa en local sin bloquear al usuario,
//          y lista para sincronizar apenas exista un servidor REST activo.
// ============================================================================

import 'package:dio/dio.dart';

import '../logging/app_logger.dart';
import 'cloud_sync_gateway.dart';

/// Adaptador REST predeterminado para `CloudSyncGateway`.
class RestCloudSyncGateway implements CloudSyncGateway {
  RestCloudSyncGateway(this._dio);

  final Dio _dio;

  // QUÉ HACE: Verifica si hay una URL base válida distinta de cadena vacía.
  // CÓMO: Inspecciona `_dio.options.baseUrl`.
  // POR QUÉ: Evita intentos de red innecesarios si no hay servidor asignado.
  @override
  bool get isConfigured => _dio.options.baseUrl.trim().isNotEmpty;

  @override
  Future<CloudSyncResult> pushUser(Map<String, dynamic> userPayload) =>
      _postSingle('/sync/users', userPayload);

  @override
  Future<CloudSyncResult> pushZone(Map<String, dynamic> zonePayload) =>
      _postSingle('/sync/zones', zonePayload);

  @override
  Future<CloudSyncResult> pushSchedule(Map<String, dynamic> schedulePayload) =>
      _postSingle('/sync/schedules', schedulePayload);

  @override
  Future<CloudSyncResult> pushAttendanceBatch(
    List<Map<String, dynamic>> records,
  ) async {
    if (!isConfigured || records.isEmpty) return CloudSyncResult.offline;
    try {
      final response = await _dio.post(
        '/attendance/sync',
        data: {'records': records},
      );
      final ok = (response.statusCode ?? 500) < 300;
      return CloudSyncResult(synced: ok, syncedCount: ok ? records.length : 0);
    } catch (e) {
      AppLogger.warning('RestCloudSyncGateway batch sync offline: $e');
      return CloudSyncResult.offline;
    }
  }

  @override
  Future<Map<String, List<Map<String, dynamic>>>> pullSharedState() async {
    if (!isConfigured) return const {};
    try {
      final response = await _dio.get('/sync/state');
      final data = response.data;
      if (data is! Map<String, dynamic>) return const {};
      return {
        for (final key in const ['users', 'zones', 'schedules'])
          key: (data[key] as List? ?? const [])
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList(),
      };
    } catch (e) {
      AppLogger.warning('RestCloudSyncGateway pull offline: $e');
      return const {};
    }
  }

  Future<CloudSyncResult> _postSingle(
    String path,
    Map<String, dynamic> payload,
  ) async {
    if (!isConfigured) return CloudSyncResult.offline;
    try {
      final response = await _dio.post(path, data: payload);
      final ok = (response.statusCode ?? 500) < 300;
      return CloudSyncResult(synced: ok, syncedCount: ok ? 1 : 0);
    } catch (e) {
      AppLogger.warning('RestCloudSyncGateway POST $path offline: $e');
      return CloudSyncResult.offline;
    }
  }
}
