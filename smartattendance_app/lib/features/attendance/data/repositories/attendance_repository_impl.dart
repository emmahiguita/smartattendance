// ============================================================================
// ARCHIVO: attendance_repository_impl.dart
// QUÉ HACE: Implementación del contrato `AttendanceRepository` con soporte
//           online-first y respaldo offline determinista en SQLite.
// PARA QUÉ SIRVE: Orquesta registro de marcas, consultas de historial, estado
//                 diario y sincronización de registros pendientes.
// CÓMO FUNCIONA: Ejecuta peticiones Dio y, ante errores de red, delega en
//                `attendance_local_mapper.dart` y `attendance_sync_helper.dart`.
// POR QUÉ: Cumple Clean Architecture (DIP), SRP y límite < 199 líneas físicas.
// ============================================================================

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/localstore/local_database_service.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/attendance_entity.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../models/attendance_model.dart';
import '../models/today_employee_status.dart';
import 'attendance_local_mapper.dart';
import 'attendance_sync_helper.dart';

/// Repositorio principal de asistencias con tolerancia offline.
final class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl(
    this._dio,
    this._localDb, {
    LocationService location = const LocationService(),
  }) : _location = location;

  final Dio _dio;
  final LocalDatabaseService _localDb;
  final LocationService _location;

  @override
  Future<AttendanceEntity> register(int userId, {String? tipo}) async {
    final uuidMarca = const Uuid().v4();
    final now = DateTime.now();
    final location = await _location.capture();

    try {
      AppLogger.logApiCall('POST', '/attendance/', data: {'usuario_id': userId, 'tipo': tipo, 'uuid_marca': uuidMarca});
      final response = await _dio.post('/attendance/', data: {
        'usuario_id': userId,
        if (tipo != null) 'tipo': tipo,
        'uuid_marca': uuidMarca,
        if (location != null) 'latitud': location.lat,
        if (location != null) 'longitud': location.lng,
        if (location?.dir != null) 'direccion': location!.dir,
      });
      return AttendanceModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (!_isNetworkError(e)) rethrow;
      AppLogger.warning('Sin red. Guardando marca en cola SQLite local: $e');
      return saveOfflineAttendance(_localDb, uuidMarca: uuidMarca, userId: userId, now: now, tipo: tipo, location: location);
    }
  }

  @override
  Future<int> syncPendingRecords() => syncPendingAttendanceRecords(_dio, _localDb);

  @override
  Future<int> getPendingCount() => _localDb.countPendingOfflineAttendances();

  @override
  Future<List<AttendanceEntity>> getByUser(int userId) async {
    try {
      AppLogger.logApiCall('GET', '/attendance/user/$userId');
      final response = await _dio.get('/attendance/user/$userId');
      final list = (response.data as List).map((e) => AttendanceModel.fromJson(e as Map<String, dynamic>)).toList();
      for (final a in list) {
        await _localDb.insertAttendanceRecord({
          'id': a.id,
          'usuario_id': a.usuarioId,
          'tipo': a.tipo,
          'fecha': a.fecha.toIso8601String(),
          'hora': '${a.hora.hour.toString().padLeft(2, '0')}:${a.hora.minute.toString().padLeft(2, '0')}:${a.hora.second.toString().padLeft(2, '0')}',
          'latitud': a.latitud,
          'longitud': a.longitud,
          'direccion': a.direccion,
          'nombre': a.nombreEmpleado,
          'apellido': a.apellidoEmpleado,
          'cedula': a.cedulaEmpleado,
          'cargo': a.cargoEmpleado,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
      cacheEmployeesFromAttendance(_localDb, list);
      return list;
    } on DioException catch (e) {
      if (!_isNetworkError(e)) rethrow;
      return mapRowsToAttendanceModels(await _localDb.getAttendanceHistory(userId));
    }
  }

  @override
  Future<List<AttendanceEntity>> getAll() async {
    try {
      AppLogger.logApiCall('GET', '/attendance/');
      final response = await _dio.get('/attendance/');
      return (response.data as List).map((e) => AttendanceModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      if (!_isNetworkError(e)) rethrow;
      return mapRowsToAttendanceModels(await _localDb.getAllAttendanceHistory());
    }
  }

  @override
  Future<List<AttendanceEntity>> getAllWithUsers() async {
    try {
      AppLogger.logApiCall('GET', '/attendance/with-users');
      final response = await _dio.get('/attendance/with-users');
      final list = (response.data as List).map((e) => AttendanceModel.fromJson(e as Map<String, dynamic>)).toList();
      cacheEmployeesFromAttendance(_localDb, list);
      return list;
    } on DioException catch (e) {
      if (!_isNetworkError(e)) rethrow;
      return getAll();
    }
  }

  @override
  Future<List<TodayEmployeeStatus>> getTodayStatus() async {
    try {
      AppLogger.logApiCall('GET', '/attendance/today-status');
      final response = await _dio.get('/attendance/today-status');
      final list = (response.data as List).map((e) => TodayEmployeeStatus.fromJson(e as Map<String, dynamic>)).toList();
      cacheEmployeesFromStatus(_localDb, list);
      return list;
    } on DioException catch (e) {
      if (!_isNetworkError(e)) rethrow;
      return buildLocalTodayStatus(_localDb);
    }
  }

  bool _isNetworkError(DioException e) =>
      e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.connectionError ||
      (e.type == DioExceptionType.unknown && e.error != null && e.error.toString().contains('SocketException'));
}

/// Proveedor Riverpod de `AttendanceRepository`.
final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepositoryImpl(
    ref.watch(dioProvider),
    ref.watch(localDatabaseServiceProvider),
  );
});
