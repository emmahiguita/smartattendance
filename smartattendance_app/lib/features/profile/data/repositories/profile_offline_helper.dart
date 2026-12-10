// ============================================================================
// ARCHIVO: profile_offline_helper.dart
// QUÉ HACE: Persistencia offline de cambios de perfil, copia local de foto
//           y sincronización por lotes contra `/users/me/sync`.
// PARA QUÉ SIRVE: Desacopla la lógica offline/SQLite de `ProfileRepositoryImpl`.
// CÓMO FUNCIONA: Guarda cambios serializados en JSON válido (`jsonEncode`),
//                copia la foto en documentos y sincroniza los registros pendientes.
// POR QUÉ: Cumple SRP, corrige serialización JSON y mantiene < 199 líneas.
// ============================================================================

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../../core/localstore/local_database_service.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../auth/domain/entities/user_entity.dart';

/// Guarda actualización de perfil en SQLite y encola JSON para sincronización.
Future<UserEntity> saveProfileOffline(
  LocalDatabaseService localDb,
  int userId, {
  String? nombre,
  String? apellido,
  String? correo,
  String? fechaNacimiento,
  String? telefono,
  String? direccion,
}) async {
  final userRow = await _getLocalUserRow(localDb, userId);
  await localDb.updateLocalUser(
    userId,
    nombre: nombre,
    apellido: apellido,
    correo: correo,
    telefono: telefono,
    direccion: direccion,
    fechaNacimiento: fechaNacimiento,
  );

  final pending = <String, dynamic>{
    if (nombre != null) 'nombre': nombre,
    if (apellido != null) 'apellido': apellido,
    if (correo != null) 'correo': correo,
    if (fechaNacimiento != null) 'fecha_nacimiento': fechaNacimiento,
    if (telefono != null) 'telefono': telefono,
    if (direccion != null) 'direccion': direccion,
  };
  if (pending.isNotEmpty) {
    await localDb.insertOfflineProfileChange(userId, jsonEncode(pending));
  }

  return _rowToEntity({
    ...?userRow,
    if (nombre != null) 'nombre': nombre,
    if (apellido != null) 'apellido': apellido,
    if (correo != null) 'correo': correo,
    if (telefono != null) 'telefono': telefono,
    if (direccion != null) 'direccion': direccion,
    if (fechaNacimiento != null) 'fecha_nacimiento': fechaNacimiento,
  });
}

/// Copia la foto de perfil a almacenamiento local y actualiza SQLite.
Future<UserEntity> savePhotoOffline(
  LocalDatabaseService localDb,
  String filePath,
  int userId,
) async {
  final dir = await getApplicationDocumentsDirectory();
  final destPath = p.join(dir.path, 'profile_photo_$userId${p.extension(filePath)}');
  if (await File(destPath).exists()) await File(destPath).delete();
  await File(filePath).copy(destPath);
  await localDb.updateLocalUser(userId, fotoUrl: destPath);

  final userRow = await _getLocalUserRow(localDb, userId);
  return _rowToEntity({...?userRow, 'foto_url': destPath});
}

/// Sincroniza cambios de perfil pendientes con el backend.
Future<int> syncPendingProfileChanges(Dio? dio, LocalDatabaseService localDb) async {
  if (dio == null) return 0;
  final pending = await localDb.getPendingOfflineProfiles();
  if (pending.isEmpty) return 0;

  AppLogger.info('Sincronizando ${pending.length} cambios de perfil offline...');
  final payload = pending.map((row) {
    Map<String, dynamic> changesMap;
    try {
      changesMap = Map<String, dynamic>.from(jsonDecode(row['changes'] as String) as Map);
    } catch (_) {
      changesMap = {};
    }
    return {'client_id': row['id'], 'changes': changesMap};
  }).toList();

  try {
    final response = await dio.post('/users/me/sync', data: {'changes': payload});
    if (response.statusCode != 200) return 0;
    final data = response.data as Map<String, dynamic>;
    final detalles = data['detalles'] as List<dynamic>? ?? [];
    final exitosos = <int>[];
    for (final d in detalles) {
      final detail = d as Map<String, dynamic>;
      final status = detail['status'] as String? ?? '';
      final clientId = detail['client_id'] as int?;
      if (clientId != null && (status == 'creado' || status == 'duplicado_ignorado')) {
        exitosos.add(clientId);
      }
    }
    if (exitosos.isNotEmpty) await localDb.markProfilesAsSynced(exitosos);
    return exitosos.length;
  } catch (e) {
    AppLogger.warning('Fallo durante sync de perfil offline: $e');
    return 0;
  }
}

Future<Map<String, dynamic>?> _getLocalUserRow(LocalDatabaseService localDb, int userId) async {
  final db = await localDb.database;
  var results = await db.query('usuarios_locales', where: 'id = ?', whereArgs: [userId], limit: 1);
  if (results.isEmpty) {
    results = await db.query('empleados_cache', where: 'id = ?', whereArgs: [userId], limit: 1);
  }
  return results.isNotEmpty ? results.first : null;
}

UserEntity _rowToEntity(Map<String, dynamic> row) {
  if (row.isEmpty) {
    throw Exception('Usuario local no encontrado. Inicia sesión online primero.');
  }
  return UserEntity(
    id: row['id'] as int,
    nombre: row['nombre'] as String,
    apellido: (row['apellido'] as String?) ?? '',
    cedula: (row['cedula'] as String?) ?? '',
    correo: (row['correo'] as String?) ?? '',
    cargo: (row['cargo'] as String?) ?? 'Empleado',
    fechaNacimiento: row['fecha_nacimiento'] as String?,
    telefono: row['telefono'] as String?,
    direccion: row['direccion'] as String?,
    fotoUrl: row['foto_url'] as String?,
  );
}
