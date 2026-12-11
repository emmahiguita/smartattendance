// ============================================================================
// ARCHIVO: device_state_sync.dart
// QUÉ HACE: Sincroniza el estado operativo completo (usuarios, zonas, equipos,
//           operarios y horarios) entre SQLite local y el backend `/sync/*`.
// CÓMO FUNCIONA: Adjunta el JWT de `FlutterSecureStorage`, registra nuevas
//                cuentas en `/users/`, sube tablas locales a `/sync/push` y
//                descarga `/sync/state` delegando la fusión a `device_state_merger`.
// POR QUÉ: Permite que un Supervisor cree un operario u horario en un celular
//          y el Operario inicie sesión y marque al instante en otro celular.
// ============================================================================

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/photo_attendance/data/photo_database.dart';
import '../config/app_config.dart';
import '../localstore/local_database_service.dart';
import '../logging/app_logger.dart';
import 'device_state_merger.dart';

abstract final class DeviceStateSync {
  static const _storage = FlutterSecureStorage();

  static Future<Dio> _client({String? tokenOverride}) async {
    final token = (tokenOverride ?? await _storage.read(key: AppConfig.keyAccessToken) ?? '').trim();
    return Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      ),
    );
  }

  /// Registra el usuario en `/users/` del backend para habilitar login remoto.
  static Future<bool> registerRemoteUser({
    required String name,
    required String document,
    required String role,
    required String password,
  }) async {
    try {
      final parts = name.trim().split(RegExp(r'\s+'));
      final dio = await _client();
      final res = await dio.post('/users/', data: {
        'nombre': parts.first,
        'apellido': parts.length > 1 ? parts.skip(1).join(' ') : parts.first,
        'cedula': document.trim(),
        'correo': '${document.trim()}@buentiempo.local',
        'cargo': role.trim(),
        'password': password,
      });
      return (res.statusCode ?? 500) < 300;
    } catch (e) {
      AppLogger.warning('DeviceStateSync.registerRemoteUser omitido: $e');
      return false;
    }
  }

  /// Sube el estado operativo local hacia `/sync/push` sin bloquear la UI.
  static Future<bool> pushFromLocal({
    PhotoDatabase? photoDb,
    LocalDatabaseService? localDb,
  }) async {
    try {
      final pDb = await (photoDb ?? PhotoDatabase()).database;
      final lDb = await (localDb ?? LocalDatabaseService()).database;
      final users = await lDb.query('usuarios_locales');
      final zones = await pDb.query('work_zones');
      final crews = await pDb.rawQuery('''
        SELECT c.name, c.supervisor_document, c.driver_document,
               c.valid_from, c.valid_until, z.name AS zone_name
        FROM crews c LEFT JOIN work_zones z ON c.zone_id = z.id
      ''');
      final workers = await pDb.rawQuery('''
        SELECT w.name, w.document, w.job, w.schedule_json,
               w.authorization_reference, w.authorization_policy,
               w.authorization_at, c.name AS crew_name
        FROM workers w LEFT JOIN crews c ON w.crew_id = c.id
      ''');
      final templates = await pDb.query('shift_templates');
      final dio = await _client();
      final res = await dio.post('/sync/push', data: {
        'users': users.map(_cleanUser).toList(),
        'work_zones': zones.map(_cleanZone).toList(),
        'crews': crews,
        'workers': workers,
        'shift_templates': templates.map(_cleanTemplate).toList(),
      });
      return (res.statusCode ?? 500) < 300;
    } catch (e) {
      AppLogger.warning('DeviceStateSync.pushFromLocal omitido (offline): $e');
      return false;
    }
  }

  /// Descarga el estado compartido desde `/sync/state` y lo fusiona en SQLite.
  static Future<bool> pullToLocal({
    PhotoDatabase? photoDb,
    LocalDatabaseService? localDb,
    String? tokenOverride,
  }) async {
    try {
      final dio = await _client(tokenOverride: tokenOverride);
      final res = await dio.get('/sync/state');
      if ((res.statusCode ?? 500) >= 300 || res.data is! Map<String, dynamic>) {
        return false;
      }
      final pDb = await (photoDb ?? PhotoDatabase()).database;
      final lDb = await (localDb ?? LocalDatabaseService()).database;
      await mergeRemoteStateIntoLocal(
        localDb: lDb,
        photoDb: pDb,
        data: res.data as Map<String, dynamic>,
      );
      return true;
    } catch (e) {
      AppLogger.warning('DeviceStateSync.pullToLocal omitido (offline): $e');
      return false;
    }
  }

  static Map<String, dynamic> _cleanUser(Map<String, Object?> r) => {
        'cedula': r['cedula'], 'nombre': r['nombre'], 'apellido': r['apellido'],
        'correo': r['correo'], 'cargo': r['cargo'], 'telefono': r['telefono'],
        'is_admin': r['is_admin'], 'password_hash': r['password_hash'],
      };

  static Map<String, dynamic> _cleanZone(Map<String, Object?> r) => {
        'name': r['name'], 'latitude': r['latitude'], 'longitude': r['longitude'],
        'radius_m': r['radius_m'], 'address': r['address'],
      };

  static Map<String, dynamic> _cleanTemplate(Map<String, Object?> r) => {
        'name': r['name'], 'start_minute': r['start_minute'],
        'end_minute': r['end_minute'], 'daily_minutes': r['daily_minutes'],
        'deduct_lunch': r['deduct_lunch'], 'night_start_minute': r['night_start_minute'],
        'night_end_minute': r['night_end_minute'], 'weekdays': r['weekdays'],
        'enable_mark_window': r['enable_mark_window'],
        'mark_start_minute': r['mark_start_minute'], 'mark_end_minute': r['mark_end_minute'],
      };
}
