// ============================================================================
// ARCHIVO: admin_recovery_service.dart
// QUÉ HACE: Gestiona cambio de contraseña del Administrador Superior, creación
//           de Clave de Reinicio Maestra (`BT-XXXX-XXXX-XXXX`) y recuperación
//           100% offline con PBKDF2-HMAC-SHA256 y bloqueo anti-fuerza bruta.
// PARA QUÉ SIRVE: Garantiza que el Administrador Superior pueda cambiar su
//                 clave cuando quiera y recuperarla si la olvida, sin guardar
//                 nunca secretos en texto plano.
// CÓMO FUNCIONA: Almacena únicamente hashes PBKDF2 en `FlutterSecureStorage` y
//                actualiza `usuarios_locales.password_hash` en SQLite.
// POR QUÉ: Cumple Clean Architecture (SRP), seguridad criptográfica (< 199 lín).
// ============================================================================

import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../../core/localstore/local_database_service.dart';
import '../../../../core/localstore/secure_storage_provider.dart';
import '../../../../core/utils/roles.dart';
import 'datasources/local_auth_datasource.dart';
import 'datasources/local_password.dart';

/// Servicio criptográfico para cambio y recuperación de clave de Administrador.
class AdminRecoveryService {
  AdminRecoveryService(this._storage, this._dbService);

  static const _kRecoveryHash = 'admin_master_recovery_hash';
  static const _kRecoveryCreatedAt = 'admin_master_recovery_created_at';
  static const _kRecoveryAttempts = 'admin_master_recovery_attempts';
  static const _kRecoveryBlocked = 'admin_master_recovery_blocked';
  static const _kAdminPin = 'attendance_admin_code';
  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const int _maxAttempts = 5;

  final FlutterSecureStorage _storage;
  final LocalDatabaseService _dbService;

  /// Valida fortaleza mínima de nueva contraseña administrativa.
  static void validatePasswordStrength(String password, String confirm) {
    final p = password.trim();
    if (p.length < 8) {
      throw const FormatException('La contraseña debe tener al menos 8 caracteres.');
    }
    if (!RegExp(r'[A-Z]').hasMatch(p) || !RegExp(r'[a-z]').hasMatch(p)) {
      throw const FormatException('Incluye al menos una mayúscula y una minúscula.');
    }
    if (!RegExp(r'[0-9\W_]').hasMatch(p)) {
      throw const FormatException('Incluye al menos un número o símbolo.');
    }
    if (p != confirm.trim()) {
      throw const FormatException('Las contraseñas no coinciden.');
    }
  }

  /// Normaliza una clave de reinicio eliminando espacios y pasando a mayúsculas.
  static String _normalizeKey(String raw) =>
      raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');

  /// Indica si el Administrador ya generó una Clave de Reinicio Maestra.
  Future<bool> hasRecoveryKey() async =>
      (await _storage.read(key: _kRecoveryHash))?.isNotEmpty == true;

  /// Retorna la fecha ISO de creación de la Clave de Reinicio actual.
  Future<String?> recoveryKeyCreatedAt() =>
      _storage.read(key: _kRecoveryCreatedAt);

  /// Genera una Clave de Reinicio criptográficamente segura (`BT-XXXX-XXXX-XXXX`),
  /// guarda únicamente su hash PBKDF2 y retorna el código una sola vez al usuario.
  Future<String> generateAndStoreRecoveryKey() async {
    final rng = Random.secure();
    String block() => List.generate(
          4,
          (_) => _alphabet[rng.nextInt(_alphabet.length)],
        ).join();
    final key = 'BT-${block()}-${block()}-${block()}';
    final hash = await LocalPassword.hash(key);
    final nowIso = DateTime.now().toIso8601String();
    await Future.wait([
      _storage.write(key: _kRecoveryHash, value: hash),
      _storage.write(key: _kRecoveryCreatedAt, value: nowIso),
      _storage.delete(key: _kRecoveryAttempts),
      _storage.delete(key: _kRecoveryBlocked),
    ]);
    return key;
  }

  /// Cambia la contraseña del Administrador validando su contraseña actual.
  Future<void> changeAdminPassword({
    required String cedula,
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    validatePasswordStrength(newPassword, confirmPassword);
    final cleanDoc = cedula.trim();
    final row = await _dbService.getLocalUserByCedula(cleanDoc);
    if (row == null) {
      throw const FormatException('Cuenta de administrador no encontrada.');
    }
    final stored = (row['password_hash'] as String? ?? '').trim();
    final current = currentPassword.trim();
    final valid = stored.startsWith('pbkdf2-sha256\$')
        ? await LocalPassword.verify(current, stored)
        : LocalAuthDataSource.verifyLocalCredential(cleanDoc, current, stored);
    if (!valid) {
      throw const FormatException('La contraseña actual es incorrecta.');
    }
    final nextHash = await LocalPassword.hash(newPassword.trim());
    final db = await _dbService.database;
    await db.update(
      'usuarios_locales',
      {'password_hash': nextHash},
      where: 'cedula = ?',
      whereArgs: [cleanDoc],
    );
  }

  /// Restablece la contraseña del Administrador Superior usando su Clave de
  /// Reinicio Maestra (100% offline) y limpia bloqueos/PIN temporal.
  Future<void> resetWithRecoveryKey({
    required String cedula,
    required String recoveryKey,
    required String newPassword,
    required String confirmPassword,
  }) async {
    validatePasswordStrength(newPassword, confirmPassword);
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    final blocked =
        int.tryParse(await _storage.read(key: _kRecoveryBlocked) ?? '0') ?? 0;
    if (nowMs < blocked) {
      throw const FormatException(
        'Demasiados intentos. Espera 5 minutos antes de reintentar.',
      );
    }

    final savedHash = await _storage.read(key: _kRecoveryHash);
    if (savedHash == null || savedHash.isEmpty) {
      throw const FormatException(
        'Aún no hay Clave de Reinicio configurada en este dispositivo.',
      );
    }

    final cleanDoc = cedula.trim();
    final row = await _dbService.getLocalUserByCedula(cleanDoc);
    final cargo = (row?['cargo'] as String? ?? '').trim();
    if (row == null || !AppRoles.isStrictAdmin(cargo)) {
      await _registerFailure();
      throw const FormatException('Cédula no corresponde a un Administrador.');
    }

    final validKey =
        await LocalPassword.verify(_normalizeKey(recoveryKey), savedHash);
    if (!validKey) {
      await _registerFailure();
      throw const FormatException('Clave de Reinicio Maestra incorrecta.');
    }

    final nextHash = await LocalPassword.hash(newPassword.trim());
    final db = await _dbService.database;
    await db.update(
      'usuarios_locales',
      {'password_hash': nextHash},
      where: 'cedula = ?',
      whereArgs: [cleanDoc],
    );
    await Future.wait([
      _storage.delete(key: _kRecoveryAttempts),
      _storage.delete(key: _kRecoveryBlocked),
      _storage.delete(key: _kAdminPin),
    ]);
  }

  Future<void> _registerFailure() async {
    final next =
        (int.tryParse(await _storage.read(key: _kRecoveryAttempts) ?? '0') ??
                0) +
            1;
    if (next >= _maxAttempts) {
      final until = DateTime.now().toUtc().add(const Duration(minutes: 5));
      await _storage.write(
        key: _kRecoveryBlocked,
        value: '${until.millisecondsSinceEpoch}',
      );
      await _storage.write(key: _kRecoveryAttempts, value: '0');
    } else {
      await _storage.write(key: _kRecoveryAttempts, value: '$next');
    }
  }
}

/// Provider Riverpod inyectando almacenamiento seguro y base de datos local.
final adminRecoveryServiceProvider = Provider<AdminRecoveryService>((ref) {
  return AdminRecoveryService(
    ref.watch(secureStorageProvider),
    LocalDatabaseService(),
  );
});
