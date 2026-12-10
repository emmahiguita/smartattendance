// ============================================================================
// ARCHIVO: photo_mark_writer.dart
// QUÉ HACE: Persiste en SQLite la marcación biométrica con GPS real, validando
//           geocerca, reloj satelital, horario, unicidad y secuencia de jornada.
// CÓMO FUNCIONA:
// 1. Para colaboradores exige secuencia lógica (`entrada` -> `salida_almuerzo`
//    -> `regreso_almuerzo` -> `salida`); solo Administradores pueden corregir
//    fuera de secuencia.
// 2. Encola en `LocalDatabaseService` usando ID temporal negativo si no existe
//    en `usuarios_locales` y registra advertencias en `AppLogger` sin silenciarlas.
// POR QUÉ: Blinda integridad de nómina y sincronización offline (< 190 líneas).
// ============================================================================

import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/location/traccar_service.dart';
import '../../../../core/utils/attendance_type.dart';
import '../domain/attendance_location.dart';
import '../domain/local_actor.dart';
import '../domain/mark_sequence.dart';
import '../domain/photo_record.dart';
import '../domain/work_schedule.dart';
import 'capture_gate.dart';
import 'offline_sync_enqueuer.dart';
import 'photo_database.dart';
import 'photo_row_mapper.dart';

class PhotoMarkWriter {
  PhotoMarkWriter(this.database, this.actor);
  final PhotoDatabase database;
  final LocalActor actor;

  Future<void> prepare(LocalWorker worker) async {
    final db = await database.database;
    await CaptureGate(actor).employee(db, worker.id);
  }

  Future<PhotoRecord> save(
    LocalWorker worker,
    String type,
    String path, {
    required AttendanceLocation location,
    String? captureId,
  }) async {
    final id = captureId ?? const Uuid().v4();
    if (!RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(id)) {
      throw const FormatException('Identificador de captura inválido.');
    }
    if (!attendanceTypes.contains(type)) {
      throw const FormatException('Tipo de asistencia no reconocido.');
    }

    final db = await database.database;
    final previous = await db.query('photo_marks', where: 'uuid = ?', whereArgs: [id]);
    if (previous.isNotEmpty) return _existing(previous.first, worker, type);

    final source = File(path);
    final size = await source.length();
    if (size == 0 || size > 8 * 1024 * 1024) {
      throw const FormatException('Foto vacía o mayor de 8 MB. Vuelve a tomarla.');
    }

    final gate = CaptureGate(actor);
    final now = DateTime.now().toUtc();
    final todayDate = ColombiaClock.day(now);
    final root = await getApplicationSupportDirectory();
    final folder = Directory(p.join(root.path, 'attendance_evidence'));
    await folder.create(recursive: true);
    final photo = await source.copy(
      p.join(folder.path, '$id-${const Uuid().v4()}${p.extension(path).toLowerCase()}'),
    );

    try {
      final result = await db.transaction<PhotoRecord>((tx) async {
        final dup = await tx.query('photo_marks', where: 'uuid = ?', whereArgs: [id]);
        if (dup.isNotEmpty) return _existing(dup.first, worker, type);

        final employee = await gate.check(tx, worker.id, location, markType: type);
        final todayMarks = await tx.rawQuery('''
          SELECT m.*, j.status FROM photo_marks m
          JOIN journeys j ON j.id = m.journey_id
          WHERE m.worker_id = ? AND j.work_date = ? AND j.status != 'void'
          ORDER BY m.captured_at DESC, m.uuid DESC
        ''', [worker.id, todayDate]);

        final priorToday = todayMarks.isEmpty ? null : todayMarks.first;
        final doneTypes = todayMarks
            .map((m) => (m['type'] as String? ?? '').toLowerCase())
            .toSet();
        final cleanType = type.trim().toLowerCase();

        if (doneTypes.contains(cleanType)) {
          throw FormatException(
              'Ya registraste "${MarkSequence.labelOf(type)}" hoy. No puedes repetirla.');
        }

        // Secuencia lógica estricta para todos los roles (Inicio -> Almuerzo -> Regreso -> Salida).
        MarkSequence.validate(priorToday?['type'] as String?, cleanType);

        final journey = (priorToday == null || priorToday['journey_id'] == null)
            ? id
            : priorToday['journey_id'] as String;
        final existingJourney = await tx.query('journeys', where: 'id = ?', whereArgs: [journey]);
        if (existingJourney.isEmpty) {
          await tx.insert('journeys', {
            'id': journey,
            'worker_id': worker.id,
            'work_date': todayDate,
            'status': 'open',
            'schedule_json': employee['schedule_json'],
            'operator_document': actor.document,
            'crew_name': employee['crew_name'],
            'zone_name': employee['zone_name'],
          });
        }

        final row = <String, Object?>{
          'uuid': id,
          'worker_id': worker.id,
          'name': employee['name'],
          'document': employee['document'],
          'job': employee['job'],
          'type': type,
          'captured_at': now.toIso8601String(),
          'local_path': photo.path,
          'latitude': location.latitude,
          'longitude': location.longitude,
          'accuracy_m': location.accuracy,
          'location_at': location.fixedAt.toUtc().toIso8601String(),
          'journey_id': journey,
          'operator_document': actor.document,
        };
        await tx.insert('photo_marks', row);

        await enqueueOfflineSyncMark(
          worker: worker,
          employee: employee,
          id: id,
          type: type,
          now: now,
          location: location,
          photoPath: photo.path,
        );

        if (cleanType == 'salida') {
          await tx.update('journeys', {'status': 'closed'}, where: 'id = ?', whereArgs: [journey]);
        }
        return photoRecordFromRow(row);
      });

      if (result.localPath != photo.path) await photo.delete();
      const TraccarService().pushPosition(
        deviceId: worker.document,
        latitude: location.latitude,
        longitude: location.longitude,
        accuracy: location.accuracy,
        zoneName: result.type,
      );
      return result;
    } catch (_) {
      if (await photo.exists()) await photo.delete();
      rethrow;
    }
  }

  PhotoRecord _existing(Map<String, Object?> row, LocalWorker worker, String type) {
    if (row['worker_id'] != worker.id || row['type'] != type) {
      throw const FormatException('La captura ya pertenece a otra marcación.');
    }
    return photoRecordFromRow(row);
  }
}
