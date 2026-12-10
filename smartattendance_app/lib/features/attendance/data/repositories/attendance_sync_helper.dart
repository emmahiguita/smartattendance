// ============================================================================
// ARCHIVO: attendance_sync_helper.dart
// QUÉ HACE: Sincroniza en lote las marcas de asistencia pendientes en SQLite
//           con el endpoint `/attendance/sync` del backend.
// PARA QUÉ SIRVE: Desacopla la lógica de batch sync de `AttendanceRepositoryImpl`.
// CÓMO FUNCIONA: Lee registros no sincronizados, codifica fotos (<= 5MB),
//                envía el lote por Dio y marca solo los UUIDs exitosos.
// POR QUÉ: Aplica SRP y mantiene archivos de repositorio < 199 líneas físicas.
// ============================================================================

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import '../../../../core/localstore/local_database_service.dart';
import '../../../../core/logging/app_logger.dart';

/// Envía marcas offline pendientes al backend y marca las procesadas.
Future<int> syncPendingAttendanceRecords(
  Dio dio,
  LocalDatabaseService localDb,
) async {
  final pending = await localDb.getPendingOfflineAttendances();
  if (pending.isEmpty) return 0;

  AppLogger.info(
    'Sincronizando ${pending.length} registros de asistencia offline con el backend...',
  );

  final payload = pending.map((row) {
    String? base64Photo;
    final fotoPath = row['foto_path'] as String?;
    if (fotoPath != null && fotoPath.isNotEmpty) {
      try {
        final file = File(fotoPath);
        if (file.existsSync() && file.lengthSync() <= 5 * 1024 * 1024) {
          base64Photo = base64Encode(file.readAsBytesSync());
        }
      } catch (_) {}
    }
    return {
      'uuid_marca': row['uuid_marca'],
      'usuario_id': row['usuario_id'],
      'fecha_hora_local': row['fecha_hora_local'],
      'tipo': row['tipo'],
      'latitud': row['latitud'],
      'longitud': row['longitud'],
      'direccion': row['direccion'],
      if (base64Photo != null) 'foto_base64': base64Photo,
    };
  }).toList();

  try {
    final response = await dio.post('/attendance/sync', data: {'records': payload});
    if (response.statusCode != 200) return 0;

    final data = response.data as Map<String, dynamic>;
    final detalles = data['detalles'] as List<dynamic>? ?? [];
    final exitosos = <String>[];
    for (final d in detalles) {
      final detail = d as Map<String, dynamic>;
      final status = detail['status'] as String? ?? '';
      final uuid = detail['uuid_marca'] as String?;
      if (uuid != null && (status == 'creado' || status == 'duplicado_ignorado')) {
        exitosos.add(uuid);
      }
    }

    if (exitosos.isNotEmpty) await localDb.markAsSynced(exitosos);
    final errores = data['errores'] as int? ?? 0;
    if (errores > 0) {
      AppLogger.warning('Sync batch: ${exitosos.length} OK, $errores errores.');
    }
    return exitosos.length;
  } catch (e) {
    AppLogger.warning('Fallo durante sincronización de registros offline: $e');
    return 0;
  }
}
