// ============================================================================
// ARCHIVO: attendance_local_mapper.dart
// QUÉ HACE: Provee mapeo SQLite <-> `AttendanceModel`, almacenamiento de marcas
//           offline, caché de empleados y cálculo local de `TodayEmployeeStatus`.
// PARA QUÉ SIRVE: Elimina código duplicado en `AttendanceRepositoryImpl` y
//                 mantiene la capa Data modular (< 199 líneas físicas).
// CÓMO FUNCIONA: Funciones puras y asíncronas sobre `LocalDatabaseService`.
// POR QUÉ: Cumple SRP y DRY al unificar el mapeo de filas SQLite.
// ============================================================================

import '../../../../core/localstore/local_database_service.dart';
import '../../../../core/location/location_service.dart';
import '../models/attendance_model.dart';
import '../models/today_employee_status.dart';

/// Convierte filas de `attendance_history` en modelos de dominio/data.
List<AttendanceModel> mapRowsToAttendanceModels(
  List<Map<String, dynamic>> rows,
) {
  return rows
      .map((r) => AttendanceModel(
            id: r['id'] as int,
            usuarioId: r['usuario_id'] as int,
            tipo: r['tipo'] as String,
            fecha: DateTime.parse(r['fecha'] as String),
            hora: _parseHora(r['hora'] as String),
            latitud: (r['latitud'] as num?)?.toDouble(),
            longitud: (r['longitud'] as num?)?.toDouble(),
            direccion: r['direccion'] as String?,
            nombreEmpleado: r['nombre'] as String?,
            apellidoEmpleado: r['apellido'] as String?,
            cedulaEmpleado: r['cedula'] as String?,
            cargoEmpleado: r['cargo'] as String?,
          ))
      .toList();
}

DateTime _parseHora(String h) {
  final parts = h.split(':');
  return DateTime(
    2000,
    1,
    1,
    int.tryParse(parts[0]) ?? 0,
    int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    int.tryParse(parts.length > 2 ? parts[2] : '0') ?? 0,
  );
}

/// Guarda una marca offline en cola de sincronización e historial local.
Future<AttendanceModel> saveOfflineAttendance(
  LocalDatabaseService localDb, {
  required String uuidMarca,
  required int userId,
  required DateTime now,
  String? tipo,
  CapturedLocation? location,
}) async {
  final effectiveType = tipo ?? 'entrada';
  await localDb.insertOfflineAttendance({
    'uuid_marca': uuidMarca,
    'usuario_id': userId,
    'fecha_hora_local': now.toIso8601String(),
    'tipo': effectiveType,
    'latitud': location?.lat,
    'longitud': location?.lng,
    'direccion': location?.dir,
    'sincronizado': 0,
    'created_at': now.toIso8601String(),
  });

  final cached = await localDb.getCachedEmpleados();
  var emp = cached.cast<Map<String, dynamic>?>().firstWhere(
        (e) => e?['id'] == userId,
        orElse: () => null,
      );
  if (emp == null) {
    final localUsers = await localDb.getAllLocalUsers();
    emp = localUsers.cast<Map<String, dynamic>?>().firstWhere(
          (u) => u?['id'] == userId,
          orElse: () => null,
        );
  }

  final h = '${now.hour.toString().padLeft(2, '0')}:'
      '${now.minute.toString().padLeft(2, '0')}:'
      '${now.second.toString().padLeft(2, '0')}';

  await localDb.insertAttendanceRecord({
    'usuario_id': userId, 'tipo': effectiveType, 'fecha': now.toIso8601String(), 'hora': h,
    'latitud': location?.lat, 'longitud': location?.lng, 'direccion': location?.dir,
    'nombre': emp?['nombre'] as String?, 'apellido': emp?['apellido'] as String?,
    'cedula': emp?['cedula'] as String?, 'cargo': emp?['cargo'] as String?,
    'created_at': now.toIso8601String(),
  });

  return AttendanceModel(
    id: -1, usuarioId: userId, tipo: effectiveType, fecha: now, hora: now,
    latitud: location?.lat, longitud: location?.lng, direccion: location?.dir,
  );
}

/// Extrae empleados únicos de asistencias y los guarda en caché local.
void cacheEmployeesFromAttendance(
  LocalDatabaseService localDb,
  List<AttendanceModel> attendances,
) {
  final seen = <int>{};
  final empleados = <Map<String, dynamic>>[];
  for (final a in attendances) {
    if (a.usuarioId > 0 && seen.add(a.usuarioId) && a.nombreEmpleado != null) {
      empleados.add({
        'id': a.usuarioId,
        'cedula': a.cedulaEmpleado ?? '',
        'nombre': a.nombreEmpleado ?? '',
        'apellido': a.apellidoEmpleado ?? '',
        'cargo': a.cargoEmpleado,
        'foto_url': null,
        'is_admin': 0,
      });
    }
  }
  if (empleados.isNotEmpty) localDb.cacheEmpleados(empleados);
}

/// Almacena empleados desde la respuesta `today-status`.
void cacheEmployeesFromStatus(
  LocalDatabaseService localDb,
  List<TodayEmployeeStatus> statuses,
) {
  final empleados = statuses
      .map((s) => {
            'id': s.id,
            'cedula': s.cedula,
            'nombre': s.nombre,
            'apellido': s.apellido,
            'cargo': s.cargo,
            'foto_url': s.fotoUrl,
            'is_admin': 0,
          })
      .toList();
  if (empleados.isNotEmpty) localDb.cacheEmpleados(empleados);
}

/// Construye el estado operativo del día actual a partir de SQLite.
Future<List<TodayEmployeeStatus>> buildLocalTodayStatus(
  LocalDatabaseService localDb,
) async {
  var empleados = await localDb.getCachedEmpleados();
  if (empleados.isEmpty) empleados = await localDb.getAllLocalUsers();

  final now = DateTime.now();
  final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  final todayRecords = await localDb.getAttendanceHistoryByDate(todayStr);

  final byUser = <int, List<Map<String, dynamic>>>{};
  for (final r in todayRecords) {
    byUser.putIfAbsent(r['usuario_id'] as int, () => []).add(r);
  }

  return empleados.map((emp) {
    final uid = emp['id'] as int;
    final records = byUser[uid] ?? const [];
    var estado = 'sin_marcar';
    String? horaEntrada;
    var minutosTarde = 0;

    if (records.isNotEmpty) {
      final entrance = records.firstWhere(
        (r) => r['tipo'] == 'entrada',
        orElse: () => records.first,
      );
      horaEntrada = entrance['hora'] as String;
      final parts = horaEntrada.split(':');
      final h = int.tryParse(parts[0]) ?? 0;
      final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
      if (h > 8 || (h == 8 && m > 30)) {
        estado = 'tarde';
        minutosTarde = (h - 8) * 60 + (m - 30);
      } else {
        estado = 'a_tiempo';
      }
    }

    return TodayEmployeeStatus(
      id: uid, nombre: emp['nombre'] as String, apellido: emp['apellido'] as String,
      cedula: emp['cedula'] as String, cargo: emp['cargo'] as String? ?? 'Empleado',
      fotoUrl: emp['foto_url'] as String?, estado: estado, horaEntrada: horaEntrada, minutosTarde: minutosTarde,
    );
  }).toList();
}
