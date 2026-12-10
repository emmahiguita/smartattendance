// ============================================================================
// ARCHIVO: offline_sync_enqueuer.dart
// QUÉ HACE: Encola una marcación biométrica en `LocalDatabaseService` para
//           sincronización diferida cuando el servidor remoto está offline.
// CÓMO FUNCIONA: Resuelve o crea un usuario local temporal (ID negativo) por
//                cédula y registra la fila pendiente en `asistencia_offline`.
// POR QUÉ: Desacopla la cola de sincronización de `PhotoMarkWriter` para
//          mantener cada archivo bajo 200 líneas y cumplir SRP.
// ============================================================================

import '../../../../core/localstore/local_database_service.dart';
import '../../../../core/logging/app_logger.dart';
import '../domain/attendance_location.dart';
import '../domain/photo_record.dart';

/// Encola la marca en `LocalDatabaseService` sin interrumpir el guardado local.
Future<void> enqueueOfflineSyncMark({
  required LocalWorker worker,
  required Map<String, Object?> employee,
  required String id,
  required String type,
  required DateTime now,
  required AttendanceLocation location,
  required String photoPath,
}) async {
  try {
    final localDb = LocalDatabaseService();
    var localUser = await localDb.getLocalUserByCedula(worker.document);
    if (localUser == null) {
      final tempId = -(await localDb.nextLocalUserId());
      final parts = (employee['name'] as String? ?? 'Colaborador').split(' ');
      await localDb.insertLocalUser({
        'id': tempId,
        'cedula': worker.document,
        'nombre': parts.first,
        'apellido': parts.length > 1 ? parts.sublist(1).join(' ') : '',
        'cargo': employee['job'] as String? ?? 'Operario',
        'is_admin': 0,
      });
      localUser = await localDb.getLocalUserByCedula(worker.document);
    }
    await localDb.insertOfflineAttendance({
      'uuid_marca': id,
      'usuario_id': (localUser?['id'] as int?) ?? -worker.id,
      'fecha_hora_local': now.toIso8601String(),
      'tipo': type,
      'latitud': location.latitude,
      'longitud': location.longitude,
      'direccion': employee['zone_name'] ?? 'Zona Operativa',
      'foto_path': photoPath,
      'sincronizado': 0,
      'created_at': now.toIso8601String(),
    });
  } catch (e) {
    AppLogger.warning('No se pudo encolar marca offline $id: $e');
  }
}
