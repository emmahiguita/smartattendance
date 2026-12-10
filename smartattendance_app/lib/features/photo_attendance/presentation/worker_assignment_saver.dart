// ============================================================================
// ARCHIVO: worker_assignment_saver.dart
// QUÉ HACE: Persiste en `LocalAdminStore` la asignación de puesto, equipo,
//           sitio geocodificado y horario con horas extras del colaborador.
// PARA QUÉ SIRVE: Desacopla la lógica de guardado de `worker_assignment_dialog.dart`.
// CÓMO FUNCIONA: Geocodifica dirección vía `TraccarService` si aplica, guarda
//                zona/cuadrilla y asigna horario/rol al trabajador.
// POR QUÉ: Cumple SRP y mantiene `worker_assignment_dialog.dart` < 199 líneas.
// ============================================================================

import '../../../../core/location/traccar_service.dart';
import '../data/local_admin_store.dart';
import '../domain/work_schedule.dart';

/// Guarda la asignación completa de un trabajador en SQLite.
Future<void> saveWorkerAssignment({
  required LocalAdminStore store,
  required int workerId,
  required int? teamId,
  required List<Map<String, Object?>> teams,
  required String siteName,
  required String siteAddress,
  required WorkSchedule? schedule,
  required int overtimeMinutes,
  required String reference,
  required String role,
}) async {
  final sName = siteName.trim();
  final sAddr = siteAddress.trim();
  if (teamId != null && (sName.isNotEmpty || sAddr.isNotEmpty)) {
    final crew = teams.where((t) => t['id'] == teamId).firstOrNull;
    if (crew != null) {
      final pt = sAddr.isNotEmpty ? await const TraccarService().geocodeAddress(sAddr) : null;
      final zoneId = await store.saveZone({
        'name': sName.isNotEmpty ? sName : 'Sitio ${crew['name']}',
        'address': sAddr,
        'latitude': pt?.latitude ?? (crew['zone_lat'] as num?)?.toDouble() ?? 4.8333,
        'longitude': pt?.longitude ?? (crew['zone_lng'] as num?)?.toDouble() ?? -75.6833,
        'radius_m': (crew['zone_radius'] as num?)?.toDouble() ?? 150.0,
      }, id: crew['zone_id'] as int?);
      await store.saveCrew({
        'name': crew['name'],
        'supervisor_document': crew['supervisor_document'],
        'driver_document': crew['driver_document'] ?? '',
        'zone_id': zoneId,
        'valid_from': crew['valid_from'],
        'valid_until': crew['valid_until'],
      }, id: teamId);
    }
  }
  final baseSched = schedule ??
      (overtimeMinutes > 0
          ? const WorkSchedule(480, true, shiftName: 'Jornada Estándar', startMinute: 480, endMinute: 1020)
          : null);
  await store.assignWorker(
    workerId,
    teamId,
    baseSched?.copyWith(assignedOvertimeMinutes: overtimeMinutes),
    reference,
    role: role,
  );
}
