// ============================================================================
// ARCHIVO: app_config.dart
// QUÉ HACE: Centraliza constantes de la app, claves de almacenamiento y la
//           resolución segura de la URL base del backend en tiempo de ejecución.
// CÓMO FUNCIONA: Resuelve `baseUrl` desde un override personalizado validado o
//                desde `EnvironmentConfig.baseUrl`, exigiendo HTTPS en release.
// POR QUÉ: Evita que una URL malformada o HTTP inseguro en producción exponga
//          tokens JWT o rompa la construcción de URLs de evidencia fotográfica.
// ============================================================================
import 'package:flutter/foundation.dart' show kReleaseMode;

import 'environment_config.dart';

/// Application-wide configuration constants.
/// baseUrl, connectTimeout y receiveTimeout se resuelven desde
/// [ServerConfig] que permite override en runtime por el usuario.
class AppConfig {
  AppConfig._();

  // ── App ─────────────────────────────────────────────────────────
  static const String appName = 'BuenTiempo';
  static const String appVersion = '1.0.0';
  static const String appYear = '2026';
  static const String companyName = 'BuenTiempo';

  static const String keyNotificationsEnabled = 'key_notifications_enabled';

  // ── API ──────────────────────────────────────────────────────
  /// URL del backend. Si el usuario configuró una manual en Settings,
  /// se usa esa. Si no, el default del ambiente compilado.
  static String _customUrl = '';
  static String get baseUrl =>
      _customUrl.isNotEmpty ? _customUrl : EnvironmentConfig.baseUrl;

  // QUÉ HACE: Aplica una URL personalizada validada para el backend.
  // CÓMO: Permite cadena vacía para volver al default; si no está vacía valida
  //       esquema, host absoluto y exige HTTPS en compilaciones release.
  // POR QUÉ: Previene downgrade a HTTP en producción e inyección de URLs inválidas.
  static void setCustomUrl(String url) {
    final clean = url.trim();
    if (clean.isEmpty) {
      _customUrl = '';
      return;
    }
    _customUrl = EnvironmentConfig.validateBaseUrl(
      clean,
      requireHttps: kReleaseMode && EnvironmentConfig.enforcedHttps,
    );
  }

  static Duration get connectTimeout => EnvironmentConfig.connectTimeout;
  static Duration get receiveTimeout => EnvironmentConfig.receiveTimeout;
  static bool get enableLogging => EnvironmentConfig.enableLogging;

  // ── Storage Keys ─────────────────────────────────────────────
  static const String keyAccessToken = 'access_token';
  static const String keyRefreshToken = 'refresh_token';
  static const String keySessionServer = 'session_server_url';
  static const String keyUserId = 'user_id';
  static const String keyUserCedula = 'user_cedula';
  static const String keyUserName = 'user_name';
  static const String keyUserRole = 'user_role';
  static const String keyUserJson = 'user_json';
  static const String keySavedCedula = 'saved_cedula';
  static const String keySavedPassword = 'saved_password';
  static const String keyCustomServerUrl = 'custom_server_url';

  // QUÉ HACE: Construye la URL absoluta de una foto de asistencia.
  // CÓMO: Remueve `/api/v1` solo si la ruta ya inicia con `/api/v1` o raíz.
  // POR QUÉ: Soporta rutas protegidas `/api/v1/attendance/photo/{uuid}`.
  static String fullPhotoUrl(String? relativePath) {
    if (relativePath == null || relativePath.isEmpty) return '';
    if (relativePath.startsWith('http://') ||
        relativePath.startsWith('https://')) {
      return relativePath;
    }
    final base = baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
    return '$base$relativePath';
  }
}
