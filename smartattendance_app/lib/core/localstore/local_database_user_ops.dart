// ============================================================================
// ARCHIVO: local_database_user_ops.dart
// QUÉ HACE: Agrupa operaciones SQLite de usuarios locales, caché de empleados,
//           actualización en cascada de IDs y cola de perfiles offline.
// PARA QUÉ SIRVE: Desacopla la gestión de identidades de la lógica de marcas.
// CÓMO FUNCIONA: Mixin sobre `LocalDatabaseBase` que consume el getter
//                asíncrono `database` y ejecuta consultas/lotes SQLite.
// POR QUÉ: Cumple SRP e ISP manteniendo cada archivo por debajo de 199 líneas.
// ============================================================================

import 'package:sqflite/sqflite.dart';
import '../logging/app_logger.dart';

/// Contrato mínimo requerido por los mixins de operaciones SQLite.
abstract class LocalDatabaseBase {
  Future<Database> get database;
}

/// Operaciones de usuarios locales, caché de empleados y perfiles pendientes.
mixin LocalDatabaseUserOps on LocalDatabaseBase {
  /// Busca usuario local por cédula. Retorna null si no existe.
  Future<Map<String, dynamic>?> getLocalUserByCedula(String cedula) async {
    final db = await database;
    final rows = await db.query(
      'usuarios_locales',
      where: 'cedula = ?',
      whereArgs: [cedula],
      limit: 1,
    );
    return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first);
  }

  /// Busca en empleados cacheados por cédula.
  Future<Map<String, dynamic>?> getCachedEmpleadoByCedula(String cedula) async {
    final db = await database;
    final rows = await db.query(
      'empleados_cache',
      where: 'cedula = ?',
      whereArgs: [cedula],
      limit: 1,
    );
    return rows.isNotEmpty ? rows.first : null;
  }

  /// Inserta una cuenta local sin reemplazar registros existentes.
  Future<void> insertLocalUser(Map<String, dynamic> user) async {
    final db = await database;
    await db.insert('usuarios_locales', user);
  }

  /// Retorna todos los usuarios locales ordenados alfabéticamente.
  Future<List<Map<String, dynamic>>> getAllLocalUsers() async {
    final db = await database;
    return db.query('usuarios_locales', orderBy: 'nombre ASC');
  }

  /// Obtiene el próximo ID secuencial para insertar un usuario local.
  Future<int> nextLocalUserId() async {
    final db = await database;
    final res = await db.rawQuery('SELECT MAX(id) as max_id FROM usuarios_locales');
    return (Sqflite.firstIntValue(res) ?? 0) + 1;
  }

  /// Actualiza solo los campos no nulos del perfil de un usuario local.
  Future<void> updateLocalUser(
    int userId, {
    String? nombre,
    String? apellido,
    String? correo,
    String? telefono,
    String? direccion,
    String? fechaNacimiento,
    String? fotoUrl,
    String? passwordHash,
  }) async {
    final db = await database;
    final values = <String, dynamic>{
      if (nombre != null) 'nombre': nombre,
      if (apellido != null) 'apellido': apellido,
      if (correo != null) 'correo': correo,
      if (telefono != null) 'telefono': telefono,
      if (direccion != null) 'direccion': direccion,
      if (fechaNacimiento != null) 'fecha_nacimiento': fechaNacimiento,
      if (fotoUrl != null) 'foto_url': fotoUrl,
      if (passwordHash != null) 'password_hash': passwordHash,
    };
    if (values.isEmpty) return;

    await db.update('usuarios_locales', values, where: 'id = ?', whereArgs: [userId]);
    AppLogger.info('Updated local user $userId: ${values.keys.join(', ')}');
  }

  /// Almacena en lote los empleados descargados del backend.
  Future<void> cacheEmpleados(List<Map<String, dynamic>> empleados) async {
    final db = await database;
    final batch = db.batch();
    final now = DateTime.now().toIso8601String();
    for (final e in empleados) {
      batch.insert('empleados_cache', {...e, 'updated_at': now}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    AppLogger.info('Cached ${empleados.length} employees locally');
  }

  /// Retorna todos los empleados cacheados.
  Future<List<Map<String, dynamic>>> getCachedEmpleados() async {
    final db = await database;
    return db.query('empleados_cache', orderBy: 'nombre ASC');
  }

  /// Retorna empleados creados offline (ID temporal negativo).
  Future<List<Map<String, dynamic>>> getPendingOfflineUsers() async {
    final db = await database;
    return db.query('empleados_cache', where: 'id < 0', orderBy: 'updated_at ASC');
  }

  /// Propaga en lote el ID real asignado por el backend a todas las tablas.
  Future<void> updateUserIdCascade(int oldTempId, int newRealId) async {
    final db = await database;
    final batch = db.batch();
    batch.update('empleados_cache', {'id': newRealId}, where: 'id = ?', whereArgs: [oldTempId]);
    batch.update('offline_attendances', {'usuario_id': newRealId}, where: 'usuario_id = ?', whereArgs: [oldTempId]);
    batch.update('offline_profiles', {'user_id': newRealId}, where: 'user_id = ?', whereArgs: [oldTempId]);
    batch.update('local_qr_codes', {'usuario_id': newRealId}, where: 'usuario_id = ?', whereArgs: [oldTempId]);
    batch.update('attendance_history', {'usuario_id': newRealId}, where: 'usuario_id = ?', whereArgs: [oldTempId]);
    await batch.commit(noResult: true);
    AppLogger.info('Cascaded user ID update from $oldTempId to $newRealId');
  }

  /// Inserta o actualiza un empleado individual en caché local.
  Future<void> insertLocalEmpleado(Map<String, dynamic> empleado) async {
    final db = await database;
    await db.insert(
      'empleados_cache',
      {...empleado, 'updated_at': DateTime.now().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Guarda un cambio de perfil pendiente de sincronizar.
  Future<void> insertOfflineProfileChange(int userId, String changes) async {
    final db = await database;
    await db.insert('offline_profiles', {
      'user_id': userId,
      'changes': changes,
      'sincronizado': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Retorna los cambios de perfil pendientes de sincronización.
  Future<List<Map<String, dynamic>>> getPendingOfflineProfiles() async {
    final db = await database;
    return db.query('offline_profiles', where: 'sincronizado = 0', orderBy: 'created_at ASC');
  }

  /// Marca como sincronizados los cambios de perfil por ID.
  Future<void> markProfilesAsSynced(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final id in ids) {
      batch.update('offline_profiles', {'sincronizado': 1}, where: 'id = ?', whereArgs: [id]);
    }
    await batch.commit(noResult: true);
  }
}
