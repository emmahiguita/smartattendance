// ============================================================================
// ARCHIVO: admin_access.dart
// QUÉ HACE: Gestiona la autorización temporal de administrador en el dispositivo
//           con código de 6-8 dígitos protegido con PBKDF2-HMAC-SHA256, bloqueo
//           contra fuerza bruta (5 intentos / 5 min) y caducidad en 10 min.
// CÓMO FUNCIONA: Almacena únicamente el hash PBKDF2 en `FlutterSecureStorage`,
//                migra códigos heredados de forma transparente y cancela el
//                `Timer` de caducidad al bloquear o destruir el notifier.
// POR QUÉ: Defensa en profundidad (cero PIN en texto plano), comparación en
//          tiempo constante y cumplimiento estricto <= 199 líneas físicas.
// ============================================================================

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../../core/auth/session_controller.dart';
import '../../../../core/localstore/secure_storage_provider.dart';
import '../../auth/data/datasources/local_password.dart';

/// Controlador de desbloqueo administrativo temporal con protección PBKDF2.
class AdminAccess extends StateNotifier<bool> {
  AdminAccess(this.storage) : super(false);

  static const _kCode = 'attendance_admin_code';
  static const _kAttempts = 'attendance_admin_attempts';
  static const _kBlocked = 'attendance_admin_blocked';
  static const int _maxAttempts = 5;

  final FlutterSecureStorage storage;
  Timer? _expiry;

  /// Indica si ya existe un código administrativo configurado en el dispositivo.
  Future<bool> hasCode() async => await storage.read(key: _kCode) != null;

  /// Comparación en tiempo constante para validar códigos heredados sin filtrar timing.
  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Valida o configura el código administrativo y habilita la sesión por 10 min.
  Future<void> unlock(String code, {String? confirmation}) async {
    if (!RegExp(r'^\d{6,8}$').hasMatch(code)) {
      throw const FormatException('Usa un código de 6 a 8 dígitos.');
    }
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    final blocked = int.tryParse(await storage.read(key: _kBlocked) ?? '0') ?? 0;
    if (nowMs < blocked) {
      throw const FormatException('Demasiados intentos. Reintenta en unos minutos.');
    }

    final saved = await storage.read(key: _kCode);
    if (saved == null) {
      if (code != confirmation) {
        throw const FormatException('Los códigos no coinciden.');
      }
      final hashed = await LocalPassword.hash(code);
      await storage.write(key: _kCode, value: hashed);
    } else {
      final isPbkdf2 = saved.startsWith('pbkdf2-sha256\$');
      final valid = isPbkdf2
          ? await LocalPassword.verify(code, saved)
          : _constantTimeEquals(saved, code);
      if (!valid) {
        await _registerFailedAttempt();
        throw const FormatException('Código incorrecto.');
      }
      // Migración transparente de códigos heredados en texto plano a PBKDF2.
      if (!isPbkdf2) {
        await storage.write(key: _kCode, value: await LocalPassword.hash(code));
      }
    }

    await Future.wait([
      storage.delete(key: _kAttempts),
      storage.delete(key: _kBlocked),
    ]);
    if (!mounted) return;
    state = true;
    _expiry?.cancel();
    _expiry = Timer(const Duration(minutes: 10), lock);
  }

  /// Registra intento fallido y bloquea por 5 minutos tras 5 errores seguidos.
  Future<void> _registerFailedAttempt() async {
    final next = (int.tryParse(await storage.read(key: _kAttempts) ?? '0') ?? 0) + 1;
    if (next >= _maxAttempts) {
      final until = DateTime.now().toUtc().add(const Duration(minutes: 5));
      await storage.write(key: _kBlocked, value: '${until.millisecondsSinceEpoch}');
      await storage.write(key: _kAttempts, value: '0');
    } else {
      await storage.write(key: _kAttempts, value: '$next');
    }
  }

  /// Bloquea inmediatamente el acceso administrativo y cancela el temporizador.
  void lock() {
    _expiry?.cancel();
    if (mounted) state = false;
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }
}

/// Cambiar de sesión bloquea de nuevo automáticamente el acceso administrativo.
final adminAccessProvider = StateNotifierProvider<AdminAccess, bool>((ref) {
  ref.watch(sessionControllerProvider);
  return AdminAccess(ref.watch(secureStorageProvider));
});
