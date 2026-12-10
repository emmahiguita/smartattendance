// ============================================================================
// ARCHIVO: real_mark_sequence_and_review_test.dart
// QUÉ HACE: Verifica con SQLite FFI real (sin mocks) la secuencia de marcación
//           del Operador, las reglas de CaptureGate y la revisión de jornadas
//           por Super Admin / Supervisor en `JourneyReviewStore`.
// CÓMO FUNCIONA: Abre `PhotoDatabase` y `LocalDatabaseService` en un directorio
//                temporal, siembra cuadrilla/zona/turno y ejecuta consultas reales.
// POR QUÉ: Certifica que el flujo completo por rol persiste y valida en SQLite.
// ============================================================================

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:smartattendance/core/localstore/local_database_service.dart';
import 'package:smartattendance/features/auth/data/datasources/local_password.dart';
import 'package:smartattendance/features/photo_attendance/data/capture_gate.dart';
import 'package:smartattendance/features/photo_attendance/data/journey_review_store.dart';
import 'package:smartattendance/features/photo_attendance/data/photo_database.dart';
import 'package:smartattendance/features/photo_attendance/data/photo_repository.dart';
import 'package:smartattendance/features/photo_attendance/domain/attendance_location.dart';
import 'package:smartattendance/features/photo_attendance/domain/local_actor.dart';
import 'package:smartattendance/features/photo_attendance/domain/mark_sequence.dart';
import 'package:smartattendance/features/photo_attendance/domain/work_schedule.dart';
import 'package:smartattendance/features/photo_attendance/domain/worker_site.dart';

void main() {
  late Directory dir;
  late PhotoDatabase photos;
  late LocalDatabaseService accounts;
  const admin = LocalActor('1007331963', true, isStrictAdmin: true);

  setUp(() async {
    LocalPassword.iterations = 1000;
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    dir = await Directory.systemTemp.createTemp('mark-seq-review-');
    await databaseFactory.setDatabasesPath(dir.path);
    photos = PhotoDatabase();
    accounts = LocalDatabaseService();
    await accounts.database;
    await photos.database;
  });

  tearDown(() async {
    LocalPassword.iterations = 600000;
    await (await photos.database).close();
    await (await accounts.database).close();
    await dir.delete(recursive: true);
  });

  test('Operador: secuencia estricta de jornada y transición permitida', () {
    // 1. Ciclo completo: Entrada -> Almuerzo -> Regreso -> Salida
    MarkSequence.validate(null, 'entrada');
    MarkSequence.validate('entrada', 'salida_almuerzo');
    MarkSequence.validate('salida_almuerzo', 'regreso_almuerzo');
    MarkSequence.validate('regreso_almuerzo', 'salida');
    // 2. Ciclo directo sin almuerzo: Entrada -> Salida
    MarkSequence.validate('entrada', 'salida');
    // 3. Bloqueos fuera de secuencia
    expect(() => MarkSequence.validate(null, 'salida'), throwsFormatException);
    expect(
      () => MarkSequence.validate('entrada', 'entrada'),
      throwsFormatException,
    );
    expect(
      () => MarkSequence.validate('salida_almuerzo', 'salida'),
      throwsFormatException,
    );
    expect(
      () => MarkSequence.validate('salida', 'entrada'),
      throwsFormatException,
    );
  });

  test('CaptureGate: valida geocerca y restringe ventana solo en entrada',
      () async {
    final db = await photos.database;
    final crewId = await db.insert('crews', {
      'name': 'Cuadrilla Norte',
      'supervisor_document': '900000002',
      'valid_from': '2026-01-01',
      'valid_until': '2027-12-31',
    });

    // Ventana imposible para "ahora" (1 minuto hace 12 horas) para probar rechazo en entrada
    final nowWall = ColombiaClock.wall(DateTime.now().toUtc());
    final pastMin = ((nowWall.hour * 60 + nowWall.minute) + 720) % 1440;
    final closedSchedule = WorkSchedule(
      480,
      true,
      shiftName: 'Turno QA',
      startMinute: 480,
      endMinute: 960,
      markStartMinute: pastMin,
      markEndMinute: (pastMin + 1) % 1440,
    );

    await PhotoRepository(photos, admin).addWorker(
      'Operador QA',
      '901000099',
      'Operario',
      password: 'PruebaSegura9',
      crewId: crewId,
      schedule: closedSchedule,
      site: const WorkerSite(
        name: 'Planta QA',
        address: 'Calle 10 # 20-30',
        latitude: 4.8133,
        longitude: -75.6961,
        radius: 120,
      ),
    );

    final workerRow = (await db.query(
      'workers',
      where: 'document = ?',
      whereArgs: ['901000099'],
    ))
        .first;
    final workerId = workerRow['id'] as int;
    const operatorActor = LocalActor('901000099', false);
    const gate = CaptureGate(operatorActor);
    final insideGps = AttendanceLocation(
      latitude: 4.8133,
      longitude: -75.6961,
      accuracy: 8,
      fixedAt: DateTime.now().toUtc(),
    );
    final outsideGps = AttendanceLocation(
      latitude: 4.8500,
      longitude: -75.7500,
      accuracy: 8,
      fixedAt: DateTime.now().toUtc(),
    );

    // Entrada fuera de ventana horaria -> rechazada
    await expectLater(
      gate.check(db, workerId, insideGps, markType: 'entrada'),
      throwsFormatException,
    );
    // Operador sin turno/ventana habilitada por Supervisor -> rechazada
    await db.update('workers', {'schedule_json': null},
        where: 'id = ?', whereArgs: [workerId]);
    await expectLater(
      gate.check(db, workerId, insideGps, markType: 'entrada'),
      throwsFormatException,
    );
    // Salida fuera de ventana de entrada -> permitida si está dentro de geocerca
    await gate.check(db, workerId, insideGps, markType: 'salida');
    // Salida fuera de geocerca -> rechazada
    await expectLater(
      gate.check(db, workerId, outsideGps, markType: 'salida'),
      throwsFormatException,
    );
  });

  test('Super Admin: aprueba jornada con extras en SQLite real y crea review_event',
      () async {
    final db = await photos.database;
    final sched =
        const WorkSchedule(480, false, startMinute: 480, endMinute: 960).encode();
    final workerId = await db.insert('workers', {
      'name': 'Carlos QA', 'document': '902000001',
      'job': 'Operario', 'schedule_json': sched,
    });
    const jId = '11111111-1111-4111-8111-111111111111';
    await db.insert('journeys', {
      'id': jId, 'worker_id': workerId, 'work_date': '2026-11-09',
      'schedule_json': sched, 'status': 'closed',
    });
    for (final m in [
      ('22222222-2222-4222-8222-222222222222', 'entrada', DateTime.utc(2026, 11, 9, 13, 0), 'in.jpg'),
      ('33333333-3333-4333-8333-333333333333', 'salida', DateTime.utc(2026, 11, 9, 23, 0), 'out.jpg'),
    ]) {
      await db.insert('photo_marks', {
        'uuid': m.$1, 'worker_id': workerId, 'name': 'Carlos QA',
        'document': '902000001', 'job': 'Operario', 'type': m.$2,
        'captured_at': m.$3.toIso8601String(), 'local_path': '${dir.path}/${m.$4}',
        'journey_id': jId,
      });
    }
    final days = await PhotoRepository(photos, admin).days();
    expect(days, hasLength(1));
    await JourneyReviewStore(photos, '1007331963').review(days.first, approve: true);
    final updated = (await db.query('journeys', where: 'id = ?', whereArgs: [jId])).first;
    final events = await db.query('review_events', where: 'journey_id = ?', whereArgs: [jId]);
    expect(updated['reviewed_by'], '1007331963');
    expect(updated['approved_seconds'], 7200);
    expect(events.single['action'], 'approve');
  });
}
