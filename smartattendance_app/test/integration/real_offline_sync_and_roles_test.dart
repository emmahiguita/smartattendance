// ============================================================================
// ARCHIVO: real_offline_sync_and_roles_test.dart
// QUÉ HACE: Verifica con SQLite FFI real y un HttpServer local real (sin mocks)
//           la cola `offline_attendances`, el envío Base64 en `/attendance/sync`
//           y la cascada de IDs en `syncPendingUsers` (Supervisor / Admin).
// CÓMO FUNCIONA: Levanta `HttpServer.bind(127.0.0.1, 0)`, apunta `Dio` a ese
//                puerto y ejecuta los repositorios reales contra SQLite temporal.
// POR QUÉ: Reemplaza la dependencia exclusiva de mocks en sincronización offline.
// ============================================================================

import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:smartattendance/core/localstore/local_database_service.dart';
import 'package:smartattendance/features/attendance/data/repositories/attendance_sync_helper.dart';
import 'package:smartattendance/features/users/data/datasources/users_remote_datasource.dart';
import 'package:smartattendance/features/users/data/repositories/users_repository_impl.dart';

void main() {
  late Directory dir;
  late LocalDatabaseService localDb;
  late HttpServer server;
  late Dio dio;
  final receivedPayloads = <Map<String, dynamic>>[];

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    dir = await Directory.systemTemp.createTemp('offline-sync-real-');
    await databaseFactory.setDatabasesPath(dir.path);
    localDb = LocalDatabaseService();
    await localDb.database;
    receivedPayloads.clear();

    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final body = await utf8.decoder.bind(req).join();
      final jsonBody = body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(body) as Map<String, dynamic>;
      receivedPayloads.add({'path': req.uri.path, 'body': jsonBody});

      req.response.headers.contentType = ContentType.json;
      if (req.uri.path == '/attendance/sync') {
        final records = (jsonBody['records'] as List).cast<Map<String, dynamic>>();
        req.response.statusCode = 200;
        req.response.write(jsonEncode({
          'errores': 0,
          'detalles': records
              .map((r) => {'uuid_marca': r['uuid_marca'], 'status': 'creado'})
              .toList(),
        }));
      } else if (req.uri.path == '/users/') {
        req.response.statusCode = 200;
        req.response.write(jsonEncode({
          'id': 501,
          'nombre': jsonBody['nombre'],
          'apellido': jsonBody['apellido'],
          'cedula': jsonBody['cedula'],
          'correo': jsonBody['correo'],
          'cargo': jsonBody['cargo'],
          'is_admin': false,
        }));
      } else {
        req.response.statusCode = 404;
      }
      await req.response.close();
    });

    dio = Dio(BaseOptions(
      baseUrl: 'http://127.0.0.1:${server.port}',
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
    ));
  });

  tearDown(() async {
    dio.close();
    await server.close(force: true);
    await (await localDb.database).close();
    await dir.delete(recursive: true);
  });

  test('Operador: encola marca con foto real en SQLite y sincroniza por HTTP',
      () async {
    final photo = File('${dir.path}/evidencia.jpg');
    await photo.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0, 0x01, 0x02]);

    await localDb.insertOfflineAttendance({
      'uuid_marca': 'aaaa1111-1111-4111-8111-111111111111',
      'usuario_id': 77,
      'fecha_hora_local': DateTime.now().toUtc().toIso8601String(),
      'tipo': 'entrada',
      'latitud': 4.8133,
      'longitud': -75.6961,
      'direccion': 'Planta QA',
      'foto_path': photo.path,
      'sincronizado': 0,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });

    expect(await localDb.countPendingOfflineAttendances(), 1);
    final synced = await syncPendingAttendanceRecords(dio, localDb);
    expect(synced, 1);
    expect(await localDb.countPendingOfflineAttendances(), 0);

    final syncCall =
        receivedPayloads.singleWhere((e) => e['path'] == '/attendance/sync');
    final sentRecord =
        ((syncCall['body'] as Map)['records'] as List).single as Map;
    expect(sentRecord['uuid_marca'], 'aaaa1111-1111-4111-8111-111111111111');
    expect(sentRecord['foto_base64'], isNotEmpty);
  });

  test('Supervisor/Admin: syncPendingUsers sincroniza usuario offline y actualiza ID en cascada',
      () async {
    const tempId = -9001;
    await localDb.insertLocalEmpleado({
      'id': tempId,
      'cedula': '1088990011',
      'nombre': 'Nuevo',
      'apellido': 'Operador',
      'correo': 'nuevo@buentiempo.co',
      'cargo': 'Operario',
      'is_admin': 0,
    });
    await localDb.insertOfflineAttendance({
      'uuid_marca': 'bbbb2222-2222-4222-8222-222222222222',
      'usuario_id': tempId,
      'fecha_hora_local': DateTime.now().toUtc().toIso8601String(),
      'tipo': 'entrada',
      'sincronizado': 0,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });

    final repo = UsersRepositoryImpl(UsersRemoteDataSource(dio), localDb);
    final syncedUsers = await repo.syncPendingUsers();
    expect(syncedUsers, 1);
    expect(await localDb.getPendingOfflineUsers(), isEmpty);

    final empleados = await localDb.getCachedEmpleados();
    expect(empleados.single['id'], 501);
    final pendingMarks = await localDb.getPendingOfflineAttendances();
    expect(pendingMarks.single['usuario_id'], 501);
  });
}
