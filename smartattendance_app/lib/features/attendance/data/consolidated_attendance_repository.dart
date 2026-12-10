// ============================================================================
// ARCHIVO: consolidated_attendance_repository.dart
// CAPA: Data / Repository
// QUÉ HACE: Expone consultas reales del Consolidado de Asistencias y delega
//           escrituras transaccionales a `consolidated_attendance_writer.dart`.
// PARA QUÉ SIRVE: Fuente única de verdad para el módulo Consolidado.
// CÓMO FUNCIONA: Consulta `PhotoDayReader`, zonas y trabajadores en SQLite.
// POR QUÉ: Cumple SRP y mantiene el archivo bajo 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import '../../photo_attendance/data/photo_database.dart';
import '../../photo_attendance/data/photo_day_reader.dart';
import '../../photo_attendance/domain/local_actor.dart';
import '../../photo_attendance/domain/photo_record.dart';
import 'consolidated_attendance_writer.dart';

/// Repositorio de consultas y correcciones del Consolidado de Asistencias.
class ConsolidatedAttendanceRepository {
  const ConsolidatedAttendanceRepository({
    required this.database,
    required this.actor,
  });

  final PhotoDatabase database;
  final LocalActor actor;

  /// Lee jornadas consolidadas respetando rango de fechas y búsqueda.
  Future<List<PhotoDay>> fetchDays({
    DateTime? from,
    DateTime? to,
    String search = '',
  }) async {
    final reader = PhotoDayReader(database, actor);
    final days = await reader.read(skip: 0, limit: 300, search: search);
    if (from == null && to == null) return days;
    final fromDate = from != null ? DateTime(from.year, from.month, from.day) : null;
    final toDate = to != null ? DateTime(to.year, to.month, to.day, 23, 59, 59) : null;
    return days.where((d) {
      if (fromDate != null && d.date.isBefore(fromDate)) return false;
      if (toDate != null && d.date.isAfter(toDate)) return false;
      return true;
    }).toList();
  }

  /// Obtiene las sedes/zonas reales registradas en SQLite.
  Future<List<String>> fetchAvailableZones() async {
    final db = await database.database;
    final zones = <String>{'Sede Principal Operativa'};
    try {
      final rows = await db.rawQuery('SELECT name FROM work_zones ORDER BY name ASC');
      for (final r in rows) {
        final name = r['name'] as String?;
        if (name != null && name.trim().isNotEmpty) zones.add(name.trim());
      }
      final jRows = await db.rawQuery('SELECT DISTINCT zone_name FROM journeys WHERE zone_name IS NOT NULL');
      for (final r in jRows) {
        final z = r['zone_name'] as String?;
        if (z != null && z.trim().isNotEmpty) zones.add(z.trim());
      }
    } catch (_) {}
    return zones.toList()..sort();
  }

  /// Lista todos los colaboradores registrados en SQLite.
  Future<List<Map<String, dynamic>>> fetchWorkersList() async {
    final db = await database.database;
    final rows = await db.query('workers', orderBy: 'name COLLATE NOCASE ASC');
    return rows
        .map((r) => {
              'id': r['id'] as int,
              'name': r['name'] as String,
              'document': r['document'] as String,
              'job': r['job'] as String,
              'schedule_json': r['schedule_json'] as String?,
            })
        .toList();
  }

  /// Crea una nueva jornada de asistencia manual en SQLite.
  Future<void> createManualAttendance({
    required int workerId,
    required DateTime workDate,
    required TimeOfDay entradaTime,
    TimeOfDay? salidaTime,
    required String zoneName,
    required String status,
    required int? approvedSeconds,
    required String reason,
    required String adminDocument,
  }) =>
      writeManualAttendance(
        database,
        workerId: workerId,
        workDate: workDate,
        entradaTime: entradaTime,
        salidaTime: salidaTime,
        zoneName: zoneName,
        status: status,
        approvedSeconds: approvedSeconds,
        reason: reason,
        adminDocument: adminDocument,
      );

  /// Aplica la corrección completa de una asistencia en SQLite.
  Future<void> applyCorrection({
    required String journeyId,
    required String? newZone,
    required String newStatus,
    required int? newApprovedSeconds,
    required String reason,
    required String adminDocument,
    DateTime? newDate,
    TimeOfDay? newEntradaTime,
    TimeOfDay? newSalidaTime,
    int? newWorkerId,
  }) =>
      writeAttendanceCorrection(
        database,
        journeyId: journeyId,
        newZone: newZone,
        newStatus: newStatus,
        newApprovedSeconds: newApprovedSeconds,
        reason: reason,
        adminDocument: adminDocument,
        newDate: newDate,
        newEntradaTime: newEntradaTime,
        newSalidaTime: newSalidaTime,
        newWorkerId: newWorkerId,
      );
}
