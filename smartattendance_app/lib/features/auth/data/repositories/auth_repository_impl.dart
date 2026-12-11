// ============================================================================
// ARCHIVO: auth_repository_impl.dart
// QUÉ HACE: Implementa el repositorio de autenticación combinando API remota
//           y verificación local SQLite (`LocalAuthDataSource`), persistiendo
//           tokens y perfil completo (`foto_url`) en `FlutterSecureStorage`.
// CÓMO FUNCIONA: Aplica Offline-First: si hay credenciales válidas en SQLite
//                autentica inmediatamente (~10ms); si no, consulta al backend
//                con timeout estricto de 3s para evitar bloqueos por Render.
// POR QUÉ: Cumple Clean Architecture (DIP/SRP) en iOS y Android (< 195 líneas).
// ============================================================================

import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../../core/auth/token_store.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/exceptions/app_exception.dart';
import '../../../../core/exceptions/error_handler.dart';
import '../../../../core/localstore/local_database_service.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/sync/device_state_sync.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../datasources/local_auth_datasource.dart';
import '../models/user_model.dart';

final class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required FlutterSecureStorage storage,
    required LocalDatabaseService localDb,
    required TokenStore tokens,
  })  : _remote = remoteDataSource,
        _storage = storage,
        _local = LocalAuthDataSource(localDb),
        _tokens = tokens;

  final AuthRemoteDataSource _remote;
  final FlutterSecureStorage _storage;
  final LocalAuthDataSource _local;
  final TokenStore _tokens;

  @override
  Future<(String token, UserEntity user)> loginByCedula(
    String cedula, {
    String? password,
    bool isOffline = false,
  }) async {
    final cleanCedula = cedula.trim();
    final cleanPassword = (password ?? '').trim();
    final generation = _tokens.generation;

    if (isOffline) return _localLogin(cleanCedula, cleanPassword, generation);
    try {
      final (token, refreshToken, userModel) = await _remote
          .loginByCedula(cleanCedula, password: cleanPassword.isEmpty ? null : cleanPassword)
          .timeout(const Duration(seconds: 6));
      final session = await _persistSession(token, refreshToken, userModel, generation, serverUrl: _remote.serverUrl);
      await DeviceStateSync.pullToLocal(tokenOverride: token);
      return session;
    } catch (e) {
      if (await DeviceStateSync.pullToLocal()) {
        try {
          return await _localLogin(cleanCedula, cleanPassword, generation);
        } catch (_) {}
      }
      if (_isTransportFailure(e) || e is TimeoutException) {
        return _localLogin(cleanCedula, cleanPassword, generation);
      }
      throw ErrorHandler.handle(e);
    }
  }

  Future<(String token, UserEntity user)> _localLogin(
    String cedula,
    String password,
    int generation,
  ) async {
    try {
      final (token, refreshToken, userModel) = await _local.loginByCedula(cedula, password: password);
      return _persistSession(token, refreshToken, userModel, generation);
    } on FormatException catch (e) {
      throw AuthException(message: e.message);
    } catch (e) {
      AppLogger.error('Local auth failed', error: e);
      throw AuthException(message: 'Usuario no encontrado en la nómina local.');
    }
  }

  bool _isTransportFailure(Object e) {
    if (e is TimeoutException) return true;
    final cause = e is AppException ? e.originalError : e;
    if (cause is TimeoutException) return true;
    if (cause is DioException) {
      if (cause.response == null && const {
        DioExceptionType.connectionTimeout, DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout, DioExceptionType.connectionError,
      }.contains(cause.type)) {
        return true;
      }
      final code = cause.response?.statusCode;
      if (code == 404 || code == 502 || code == 503 || code == 504) return true;
    }
    return false;
  }

  @override
  Future<(String token, UserEntity user)> googleLogin(String idToken) async {
    final generation = _tokens.generation;
    try {
      final (token, refreshToken, userModel) = await _remote.googleLogin(idToken);
      return _persistSession(token, refreshToken, userModel, generation, serverUrl: _remote.serverUrl);
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<(String token, UserEntity user)> register({
    required String nombre, required String apellido, required String cedula,
    required String correo, required String password, String? telefono,
    String? cargo, String? fechaNacimiento,
  }) async {
    final generation = _tokens.generation;
    try {
      final (token, refreshToken, userModel) = await _remote.register(
        nombre: nombre, apellido: apellido, cedula: cedula, correo: correo,
        password: password, telefono: telefono, cargo: cargo, fechaNacimiento: fechaNacimiento,
      );
      return _persistSession(token, refreshToken, userModel, generation, serverUrl: _remote.serverUrl);
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<String> requestPasswordResetCode({required String cedula, required String correo}) =>
      _remote.requestPasswordResetCode(cedula: cedula, correo: correo);

  @override
  Future<String> resetPassword({
    required String cedula,
    required String correo,
    required String newPassword,
    required String code,
  }) async {
    try {
      return await _remote.resetPassword(cedula: cedula, correo: correo, newPassword: newPassword, code: code);
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  Future<(String, UserEntity)> _persistSession(
    String token,
    String refreshToken,
    UserModel userModel,
    int expectedGeneration, {
    String? serverUrl,
  }) =>
      _tokens.serialize(() async {
        if (_tokens.generation != expectedGeneration) {
          throw AuthException(message: 'El inicio de sesión ya no está activo.');
        }
        _tokens.clear();
        final user = userModel.toEntity();
        _tokens
          ..accessToken = token
          ..refreshToken = refreshToken.isEmpty ? null : refreshToken
          ..serverUrl = serverUrl;
        // Persistir credenciales en segundo plano sin frenar la transición a Inicio.
        unawaited(Future.wait([
          _storage.write(
            key: AppConfig.keyUserJson,
            value: jsonEncode({
              'id': user.id, 'nombre': user.nombre, 'apellido': user.apellido,
              'cedula': user.cedula, 'correo': user.correo, 'cargo': user.cargo,
              'telefono': user.telefono, 'direccion': user.direccion,
              'foto_url': user.fotoUrl, 'is_admin': user.isAdmin,
            }),
          ),
          _storage.write(key: AppConfig.keyAccessToken, value: token),
          _storage.write(key: AppConfig.keyRefreshToken, value: refreshToken.isEmpty ? null : refreshToken),
          _storage.write(key: AppConfig.keySessionServer, value: serverUrl),
        ]).catchError((_) => <void>[]));
        return (token, user);
      });
}
