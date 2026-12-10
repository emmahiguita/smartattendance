// ============================================================================
// ARCHIVO: profile_repository_impl.dart
// QUÉ HACE: Implementación del contrato `ProfileRepository` con respaldo
//           offline SQLite para edición de datos y foto de perfil.
// PARA QUÉ SIRVE: Orquesta persistencia remota y local del perfil de usuario.
// CÓMO FUNCIONA: Intenta vía `ProfileRemoteDataSource` y, ante fallos de red,
//                delega en `profile_offline_helper.dart`.
// POR QUÉ: Cumple DIP, SRP y límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:dio/dio.dart';

import '../../../../core/localstore/local_database_service.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_datasource.dart';
import 'profile_offline_helper.dart';

/// Repositorio de perfil con tolerancia offline en SQLite.
final class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._remote, this._localDb, {Dio? dio}) : _dio = dio;

  final ProfileRemoteDataSource _remote;
  final LocalDatabaseService _localDb;
  final Dio? _dio;

  @override
  Future<UserEntity> updateProfile({
    String? nombre,
    String? apellido,
    String? correo,
    String? fechaNacimiento,
    String? telefono,
    String? direccion,
    int? userId,
  }) async {
    try {
      final model = await _remote.updateProfile(
        nombre: nombre,
        apellido: apellido,
        correo: correo,
        fechaNacimiento: fechaNacimiento,
        telefono: telefono,
        direccion: direccion,
      );
      return model.toEntity();
    } on DioException catch (e) {
      if (!_isNetworkError(e)) rethrow;
      AppLogger.info('Offline mode: saving profile locally');
      if (userId == null) {
        throw Exception('userId required for offline profile update');
      }
      return updateProfileOffline(
        userId,
        nombre: nombre,
        apellido: apellido,
        correo: correo,
        fechaNacimiento: fechaNacimiento,
        telefono: telefono,
        direccion: direccion,
      );
    }
  }

  /// Actualiza el perfil en modo offline y encola los cambios para sync.
  Future<UserEntity> updateProfileOffline(
    int userId, {
    String? nombre,
    String? apellido,
    String? correo,
    String? fechaNacimiento,
    String? telefono,
    String? direccion,
  }) =>
      saveProfileOffline(
        _localDb,
        userId,
        nombre: nombre,
        apellido: apellido,
        correo: correo,
        fechaNacimiento: fechaNacimiento,
        telefono: telefono,
        direccion: direccion,
      );

  @override
  Future<UserEntity> uploadPhoto(String filePath) async {
    try {
      final model = await _remote.uploadPhoto(filePath);
      return model.toEntity();
    } on DioException catch (e) {
      if (!_isNetworkError(e)) rethrow;
      AppLogger.info('Offline mode: delegating photo upload to ViewModel');
      rethrow;
    }
  }

  /// Guarda la foto local y la asocia al usuario en SQLite.
  Future<UserEntity> uploadPhotoOffline(String filePath, int userId) =>
      savePhotoOffline(_localDb, filePath, userId);

  /// Sincroniza cambios de perfil pendientes con el backend.
  Future<int> syncPendingProfiles() => syncPendingProfileChanges(_dio, _localDb);

  bool _isNetworkError(DioException e) =>
      e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.connectionError ||
      (e.type == DioExceptionType.unknown &&
          e.error != null &&
          e.error.toString().contains('SocketException'));
}
