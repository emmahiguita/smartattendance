// ============================================================================
// ARCHIVO: consolidated_attendance_writer.dart
// QUÉ HACE: Ejecuta escrituras transaccionales SQLite para crear jornadas
//           manuales y aplicar correcciones administrativas con auditoría.
// PARA QUÉ SIRVE: Separa los comandos de escritura (CQRS/SRP) de las lecturas
//                 en `consolidated_attendance_repository.dart`.
// CÓMO FUNCIONA: Abre `db.transaction`, actualiza `journeys`, sincroniza
//                `photo_marks` y registra trazabilidad en `review_events`.
// POR QUÉ: Mantiene el repositorio modular y por debajo de 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../../photo_attendance/data/photo_database.dart';

String _fmtDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Crea una jornada de asistencia manual en SQLite con auditoría.
Future<void> writeManualAttendance(
  PhotoDatabase database, {
  required int workerId, required DateTime workDate, required TimeOfDay entradaTime,
  TimeOfDay? salidaTime, required String zoneName, required String status,
  required int? approvedSeconds, required String reason, required String adminDocument,
}) async {
  final cleanReason = reason.trim();
  if (cleanReason.isEmpty) throw const FormatException('El motivo o justificación es obligatorio.');
  final db = await database.database;
  final nowIso = DateTime.now().toUtc().toIso8601String();
  final journeyId = 'manual_j_${DateTime.now().microsecondsSinceEpoch}';

  await db.transaction((txn) async {
    final wRows = await txn.query('workers', where: 'id = ?', whereArgs: [workerId], limit: 1);
    if (wRows.isEmpty) throw const FormatException('Colaborador no encontrado en SQLite.');
    final w = wRows.first;

    await txn.insert('journeys', {
      'id': journeyId, 'worker_id': workerId, 'work_date': _fmtDate(workDate),
      'schedule_json': w['schedule_json'] as String?, 'status': status,
      'reviewed_by': adminDocument, 'reviewed_at': nowIso,
      'approved_seconds': approvedSeconds, 'review_note': cleanReason,
      'operator_document': adminDocument, 'zone_name': zoneName,
    });

    final inDt = DateTime(workDate.year, workDate.month, workDate.day, entradaTime.hour, entradaTime.minute);
    await _insertManualMark(txn, journeyId, workerId, w, 'entrada', inDt, adminDocument, 0);

    if (salidaTime != null) {
      var outDt = DateTime(workDate.year, workDate.month, workDate.day, salidaTime.hour, salidaTime.minute);
      if (outDt.isBefore(inDt)) outDt = outDt.add(const Duration(days: 1));
      await _insertManualMark(txn, journeyId, workerId, w, 'salida', outDt, adminDocument, 1);
    }

    await txn.insert('review_events', {
      'journey_id': journeyId, 'action': 'admin_manual_creation',
      'admin_document': adminDocument, 'reviewed_at': nowIso,
    });
  });
}

/// Aplica una corrección administrativa completa sobre una jornada existente.
Future<void> writeAttendanceCorrection(
  PhotoDatabase database, {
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
}) async {
  final cleanReason = reason.trim();
  if (cleanReason.isEmpty) {
    throw const FormatException('El motivo de la corrección es obligatorio.');
  }
  final db = await database.database;
  final nowIso = DateTime.now().toUtc().toIso8601String();

  await db.transaction((txn) async {
    final jRows = await txn.query('journeys', where: 'id = ?', whereArgs: [journeyId], limit: 1);
    if (jRows.isEmpty) throw const FormatException('Registro no encontrado.');
    final currentJ = jRows.first;
    final targetWorkerId = newWorkerId ?? (currentJ['worker_id'] as num).toInt();

    Map<String, Object?>? targetWorker;
    if (newWorkerId != null) {
      targetWorker = (await txn.query('workers', where: 'id = ?', whereArgs: [targetWorkerId], limit: 1)).firstOrNull;
    }

    final baseDate = newDate ?? (DateTime.tryParse(currentJ['work_date'] as String? ?? '') ?? DateTime.now());
    await txn.update(
      'journeys',
      {
        'status': newStatus,
        'approved_seconds': newApprovedSeconds,
        if (newZone != null) 'zone_name': newZone,
        'work_date': _fmtDate(baseDate),
        if (newWorkerId != null) 'worker_id': targetWorkerId,
        'reviewed_by': adminDocument,
        'reviewed_at': nowIso,
        'review_note': cleanReason,
      },
      where: 'id = ?',
      whereArgs: [journeyId],
    );

    if (targetWorker != null) {
      await txn.update(
        'photo_marks',
        {
          'worker_id': targetWorkerId,
          'name': targetWorker['name'] as String,
          'document': targetWorker['document'] as String,
          'job': targetWorker['job'] as String,
        },
        where: 'journey_id = ?',
        whereArgs: [journeyId],
      );
    }

    final marks = await txn.query('photo_marks', where: 'journey_id = ?', whereArgs: [journeyId]);
    if (newDate != null) {
      for (final m in marks) {
        final cap = m['captured_at'] as String?;
        if (cap == null) continue;
        final dt = DateTime.parse(cap).toLocal();
        final shifted = DateTime(baseDate.year, baseDate.month, baseDate.day, dt.hour, dt.minute, dt.second);
        await txn.update('photo_marks', {'captured_at': shifted.toUtc().toIso8601String()}, where: 'uuid = ?', whereArgs: [m['uuid']]);
      }
    }

    await _syncMarkTime(txn, marks, journeyId, targetWorkerId, targetWorker, adminDocument, baseDate, 'entrada', newEntradaTime);
    await _syncMarkTime(txn, marks, journeyId, targetWorkerId, targetWorker, adminDocument, baseDate, 'salida', newSalidaTime);

    await txn.insert('review_events', {
      'journey_id': journeyId,
      'action': 'admin_complete_correction',
      'admin_document': adminDocument,
      'reviewed_at': nowIso,
    });
  });
}

Future<void> _insertManualMark(
  Transaction txn,
  String journeyId,
  int workerId,
  Map<String, Object?> worker,
  String type,
  DateTime dt,
  String adminDoc,
  int microOffset,
) =>
    txn.insert('photo_marks', {
      'uuid': 'manual_${type}_${DateTime.now().microsecondsSinceEpoch + microOffset}',
      'worker_id': workerId,
      'name': worker['name'] as String,
      'document': worker['document'] as String,
      'job': worker['job'] as String,
      'type': type,
      'captured_at': dt.toUtc().toIso8601String(),
      'local_path': '',
      'journey_id': journeyId,
      'operator_document': adminDoc,
    });

Future<void> _syncMarkTime(
  Transaction txn,
  List<Map<String, Object?>> marks,
  String journeyId,
  int workerId,
  Map<String, Object?>? worker,
  String adminDoc,
  DateTime baseDate,
  String type,
  TimeOfDay? time,
) async {
  final existing = marks.where((m) => m['type'] == type).firstOrNull;
  if (time == null) {
    if (type == 'salida' && existing != null) {
      await txn.delete('photo_marks', where: 'uuid = ?', whereArgs: [existing['uuid']]);
    }
    return;
  }
  final dt = DateTime(baseDate.year, baseDate.month, baseDate.day, time.hour, time.minute);
  if (existing != null) {
    await txn.update('photo_marks', {'captured_at': dt.toUtc().toIso8601String()}, where: 'uuid = ?', whereArgs: [existing['uuid']]);
    return;
  }
  final w = worker ?? (await txn.query('workers', where: 'id = ?', whereArgs: [workerId], limit: 1)).firstOrNull;
  if (w != null) await _insertManualMark(txn, journeyId, workerId, w, type, dt, adminDoc, 0);
}
