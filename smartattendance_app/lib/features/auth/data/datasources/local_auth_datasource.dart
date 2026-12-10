// ============================================================================
// ARCHIVO: local_auth_datasource.dart
// QUÉ HACE: Autentica cuentas locales contra SQLite con protección PBKDF2,
//           control anti-fuerza bruta por cédula, migración automática de
//           hashes heredados y tokens locales criptográficamente aleatorios.
// CÓMO FUNCIONA: Verifica PBKDF2-HMAC-SHA256 (o credencial heredada en tiempo
//                constante), actualiza automáticamente a 600k iteraciones y
//                genera tokens con `Random.secure()`.
// POR QUÉ: Elimina tokens predecibles, fuerza bruta ilimitada y hashes débiles
//          manteniendo compatibilidad con cuentas existentes (< 150 líneas).
// ============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:uuid/uuid.dart';
import '../../../../core/localstore/local_database_service.dart';
import '../../../../core/utils/roles.dart';
import '../models/user_model.dart';
import 'local_password.dart';

/// Fuente de autenticación local endurecida con throttling y CSPRNG.
final class LocalAuthDataSource {
  LocalAuthDataSource(this._dbService);

  final LocalDatabaseService _dbService;
  static const _uuid = Uuid();
  static const int _maxFailedAttempts = 5;
  static const Duration _lockoutDuration = Duration(minutes: 2);

  // Registro en memoria de intentos fallidos y bloqueo temporal por cédula.
  static final Map<String, int> _failedAttempts = {};
  static final Map<String, DateTime> _blockedUntil = {};

  /// Comparación en tiempo constante para evitar filtración de timing.
  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Valida únicamente la credencial heredada exacta; rechaza la cédula como clave.
  static bool verifyLocalCredential(
    String document,
    String password,
    String stored,
  ) {
    if (password.isEmpty || stored.isEmpty || password == document) {
      return false;
    }
    final legacyUuid = _uuid.v5(Namespace.oid.value, 'pwd:$document:$password');
    return _constantTimeEquals(stored, password) ||
        _constantTimeEquals(stored, legacyUuid);
  }

  /// Verifica si el usuario es estrictamente Administrador Principal / RRHH.
  static bool isStrictAdministrator(String? roleOrJob, String cedula) =>
      AppRoles.isStrictAdmin(roleOrJob, cedula: cedula);

  /// Verifica si el usuario tiene rol de Supervisor o Encargado de cuadrilla.
  static bool isSupervisorRole(String? roleOrJob) =>
      AppRoles.isSupervisorOrManager(roleOrJob);

  /// Determina si el usuario tiene acceso a funciones de gestión/supervisión.
  static bool isRoleAdmin(String? roleOrJob, String cedula) =>
      isStrictAdministrator(roleOrJob, cedula) || isSupervisorRole(roleOrJob);

  /// Genera un token aleatorio criptográficamente seguro de 192 bits.
  static String _secureToken(String prefix) {
    final rng = Random.secure();
    final bytes = List<int>.generate(24, (_) => rng.nextInt(256));
    return '$prefix${base64UrlEncode(bytes)}';
  }

  /// Indica si un hash PBKDF2 requiere normalización al costo móvil actual.
  static bool _needsHashUpgrade(String stored) {
    if (!stored.startsWith('pbkdf2-sha256\$')) return true;
    final parts = stored.split('\$');
    final iters = parts.length == 4 ? int.tryParse(parts[1]) ?? 0 : 0;
    return iters != LocalPassword.iterations;
  }

  /// Autentica una cuenta existente contra SQLite local con bloqueo anti-fuerza bruta.
  Future<(String token, String refreshToken, UserModel user)> loginByCedula(
    String cedula, {
    String? password,
  }) async {
    final cleanCedula = cedula.trim();
    final blocked = _blockedUntil[cleanCedula];
    if (blocked != null && DateTime.now().isBefore(blocked)) {
      throw const FormatException(
        'Demasiados intentos fallidos. Espera unos minutos antes de reintentar.',
      );
    }

    final input = (password ?? '').trim();
    final row = await _dbService.getLocalUserByCedula(cleanCedula);
    final stored = (row?['password_hash'] as String? ?? '').trim();

    bool valid = false;
    if (row != null && input.isNotEmpty && input != cleanCedula) {
      valid = stored.startsWith('pbkdf2-sha256\$')
          ? await LocalPassword.verify(input, stored)
          : verifyLocalCredential(cleanCedula, input, stored);
    }

    if (row == null || !valid) {
      final count = (_failedAttempts[cleanCedula] ?? 0) + 1;
      if (count >= _maxFailedAttempts) {
        _blockedUntil[cleanCedula] = DateTime.now().add(_lockoutDuration);
        _failedAttempts.remove(cleanCedula);
      } else {
        _failedAttempts[cleanCedula] = count;
      }
      throw const FormatException(
        'Credenciales locales inválidas. Inicia sesión con tu contraseña o recupera tu cuenta.',
      );
    }

    _failedAttempts.remove(cleanCedula);
    _blockedUntil.remove(cleanCedula);

    // Migración transparente en segundo plano (sin bloquear el login).
    if (_needsHashUpgrade(stored)) {
      unawaited(() async {
        try {
          final upgraded = await LocalPassword.hash(input);
          final db = await _dbService.database;
          await db.update(
            'usuarios_locales',
            {'password_hash': upgraded},
            where: 'cedula = ?',
            whereArgs: [cleanCedula],
          );
        } catch (_) {}
      }());
    }

    final user = UserModel.fromLocalRow(row);
    return (_secureToken('local_jwt_'), _secureToken('local_ref_'), user);
  }
}
