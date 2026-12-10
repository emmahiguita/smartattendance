// ============================================================================
// ARCHIVO: local_database_sync_ops.dart
// QUÉ HACE: Gestiona las colas offline de asistencias, historial local,
//           códigos QR y mensajes pendientes de sincronización.
// PARA QUÉ SIRVE: Separa la persistencia de eventos y colas de sincronización
//                 de la administración de usuarios locales.
// CÓMO FUNCIONA: Mixin sobre `LocalDatabaseBase` que ejecuta queries y lotes
//                transaccionales en SQLite.
// POR QUÉ: Aplica SRP y mantiene cada archivo por debajo de 199 líneas.
// ============================================================================

import 'package:sqflite/sqflite.dart';
import '../logging/app_logger.dart';
import 'local_database_user_ops.dart';

/// Operaciones SQLite de asistencias offline, historial, QR y mensajes.
mixin LocalDatabaseSyncOps on LocalDatabaseBase {
  /// Inserta una marca de asistencia offline pendiente de envío.
  Future<void> insertOfflineAttendance(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert(
      'offline_attendances',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    AppLogger.info('Inserted offline attendance: ${row['uuid_marca']}');
  }

  /// Lista las marcas de asistencia offline aún no sincronizadas.
  Future<List<Map<String, dynamic>>> getPendingOfflineAttendances() async {
    final db = await database;
    return db.query(
      'offline_attendances',
      where: 'sincronizado = ?',
      whereArgs: [0],
      orderBy: 'fecha_hora_local ASC',
    );
  }

  /// Cuenta cuántas marcas offline esperan sincronización.
  Future<int> countPendingOfflineAttendances() async {
    final db = await database;
    final res = await db.rawQuery(
      'SELECT COUNT(*) as count FROM offline_attendances WHERE sincronizado = 0',
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  /// Marca como sincronizadas las asistencias offline cuyos UUIDs coincidan.
  Future<void> markAsSynced(List<String> uuids) async {
    if (uuids.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final uuid in uuids) {
      batch.update(
        'offline_attendances',
        {'sincronizado': 1},
        where: 'uuid_marca = ?',
        whereArgs: [uuid],
      );
    }
    await batch.commit(noResult: true);
    AppLogger.info('Marked ${uuids.length} attendances as synced');
  }

  /// Inserta o reemplaza un registro en el historial local de asistencia.
  Future<void> insertAttendanceRecord(Map<String, dynamic> record) async {
    final db = await database;
    await db.insert(
      'attendance_history',
      record,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Obtiene el historial de asistencia de un usuario ordenado descendente.
  Future<List<Map<String, dynamic>>> getAttendanceHistory(int userId) async {
    final db = await database;
    return db.query(
      'attendance_history',
      where: 'usuario_id = ?',
      whereArgs: [userId],
      orderBy: 'fecha DESC, hora DESC',
    );
  }

  /// Obtiene todo el historial local de asistencia.
  Future<List<Map<String, dynamic>>> getAllAttendanceHistory() async {
    final db = await database;
    return db.query('attendance_history', orderBy: 'fecha DESC, hora DESC');
  }

  /// Filtra el historial local de asistencia por prefijo de fecha.
  Future<List<Map<String, dynamic>>> getAttendanceHistoryByDate(String dateStr) async {
    final db = await database;
    return db.query(
      'attendance_history',
      where: 'fecha LIKE ?',
      whereArgs: ['$dateStr%'],
      orderBy: 'hora ASC',
    );
  }

  /// Reemplaza la caché local de códigos QR activos.
  Future<void> cacheQRs(List<Map<String, dynamic>> qrs) async {
    final db = await database;
    final batch = db.batch();
    batch.delete('local_qr_codes');
    final now = DateTime.now().toIso8601String();
    for (final qr in qrs) {
      batch.insert('local_qr_codes', {
        'usuario_id': qr['usuario_id'],
        'codigo': qr['codigo'],
        'usado': 0,
        'created_at': now,
      });
    }
    await batch.commit(noResult: true);
    AppLogger.info('Cached ${qrs.length} active QR codes locally');
  }

  /// Registra un código QR generado localmente.
  Future<void> insertLocalQR(int userId, String codigo) async {
    final db = await database;
    await db.insert('local_qr_codes', {
      'usuario_id': userId,
      'codigo': codigo,
      'usado': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Consulta un código QR válido y aún no utilizado.
  Future<Map<String, dynamic>?> getValidQR(String codigo) async {
    final db = await database;
    final rows = await db.query(
      'local_qr_codes',
      where: 'codigo = ? AND usado = 0',
      whereArgs: [codigo],
      limit: 1,
    );
    return rows.isNotEmpty ? rows.first : null;
  }

  /// Marca un código QR local como consumido.
  Future<void> markQRAsUsed(String codigo) async {
    final db = await database;
    await db.update(
      'local_qr_codes',
      {'usado': 1},
      where: 'codigo = ?',
      whereArgs: [codigo],
    );
  }

  /// Encola un mensaje para envío cuando vuelva la conectividad.
  Future<void> insertOfflineMessage(
    int recipientId,
    String body, {
    String? recipientCedula,
  }) async {
    final db = await database;
    await db.insert('offline_messages', {
      'recipient_id': recipientId,
      'recipient_cedula': recipientCedula,
      'body': body,
      'sincronizado': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Retorna mensajes offline pendientes de envío.
  Future<List<Map<String, dynamic>>> getPendingOfflineMessages() async {
    final db = await database;
    return db.query(
      'offline_messages',
      where: 'sincronizado = 0',
      orderBy: 'created_at ASC',
    );
  }

  /// Marca mensajes offline como sincronizados en lote.
  Future<void> markMessagesAsSynced(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final id in ids) {
      batch.update(
        'offline_messages',
        {'sincronizado': 1},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
  }
}
