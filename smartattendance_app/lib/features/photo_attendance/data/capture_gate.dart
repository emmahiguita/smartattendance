// ============================================================================
// ARCHIVO: capture_gate.dart
// QUÉ HACE: Aplica las 4 reglas de seguridad del Administrador al marcar:
//           1. Autorización del operador sobre el colaborador (`visibleWorkers`).
//           2. Anti-manipulación de reloj local frente al timestamp GPS satelital.
//           3. Validación de la ventana horaria permitida (`isTimeWithinMarkWindow`).
//           4. Validación de la geocerca GPS real en la zona asignada.
// CÓMO FUNCIONA: Consulta `workers` filtrando por `actor.visibleWorkers`, valida
//                desfase de reloj (máx. 10 min contra `gps.fixedAt`), horario y GPS.
// POR QUÉ: Impide suplantación, alteración manual de hora y marcas fuera de zona (< 95 líneas).
// ============================================================================

import 'package:sqflite/sqflite.dart';
import '../domain/attendance_location.dart';
import '../domain/local_actor.dart';
import '../domain/work_schedule.dart';
import '../domain/work_zone.dart';

class CaptureGate {
  const CaptureGate(this.actor);
  final LocalActor actor;
  static const Duration _maxClockDrift = Duration(minutes: 10);

  /// Datos del trabajador + su zona, exigiendo permiso de visibilidad del actor.
  Future<Map<String, Object?>> employee(DatabaseExecutor db, int workerId) async {
    final rows = await db.rawQuery('''SELECT w.*, c.name crew_name,
      z.id zone_id, z.name zone_name, z.latitude zone_lat,
      z.longitude zone_lng, z.radius_m zone_radius
      FROM workers w
      LEFT JOIN crews c ON c.id=w.crew_id
      LEFT JOIN work_zones z ON z.id=c.zone_id
      WHERE w.id=? AND ${actor.visibleWorkers('w.id')}''', [
      workerId,
      ...actor.visibilityArgs,
    ]);
    if (rows.isEmpty) {
      throw const FormatException(
          'No tienes permiso para registrar asistencia de este colaborador.');
    }
    return rows.first;
  }

  /// Verifica integridad de reloj, ventana horaria de entrada y geocerca GPS real.
  /// QUÉ HACE: Valida reloj satelital, límite horario SOLO en `entrada`, y zona GPS.
  /// POR QUÉ: El supervisor abre la ventana para marcar el inicio (`entrada`); la
  ///          salida y pausas no quedan bloqueadas por el límite de entrada.
  Future<Map<String, Object?>> check(
    DatabaseExecutor db,
    int workerId,
    AttendanceLocation gps, {
    String markType = 'entrada',
  }) async {
    final row = await employee(db, workerId);
    final nowUtc = DateTime.now().toUtc();

    // 1. Verificación anti-manipulación de hora local contra timestamp satelital GPS
    final drift = nowUtc.difference(gps.fixedAt.toUtc()).abs();
    if (!actor.isStrictAdmin && drift > _maxClockDrift) {
      throw const FormatException(
          'La hora del dispositivo no coincide con la hora satelital GPS. '
          'Activa fecha y hora automáticas en tu teléfono.');
    }

    // 2. Verificación de permiso y ventana horaria del Supervisor (solo en Entrada/Inicio)
    final isEntry = markType.trim().toLowerCase() == 'entrada';
    final scheduleJson = row['schedule_json'] as String?;
    final schedule = WorkSchedule.decode(scheduleJson);
    if (isEntry && !actor.isAdmin) {
      if (schedule == null ||
          schedule.markStartMinute == null ||
          schedule.markEndMinute == null) {
        throw const FormatException(
            'Tu supervisor aún no te ha habilitado un turno con ventana horaria para marcar entrada.');
      }
    }
    if (isEntry &&
        schedule != null &&
        !schedule.isTimeWithinMarkWindow(ColombiaClock.wall(nowUtc))) {
      throw FormatException(
          'Fuera del rango horario permitido para marcar entrada (${schedule.markWindowFormatted}). '
          'Consulta con tu supervisor.');
    }

    // 3. Verificación de Geocerca GPS real
    final zoneId = row['zone_id'];
    if (zoneId == null) return row;

    final zone = WorkZone(
      zoneId as int,
      row['zone_name'] as String,
      (row['zone_lat'] as num).toDouble(),
      (row['zone_lng'] as num).toDouble(),
      (row['zone_radius'] as num).toDouble(),
    );
    if (!zone.contains(gps)) {
      throw FormatException(
          'Estás fuera de la zona "${zone.name}" asignada '
          '(precisión GPS ${gps.accuracy.toStringAsFixed(0)} m).');
    }
    return row;
  }
}
