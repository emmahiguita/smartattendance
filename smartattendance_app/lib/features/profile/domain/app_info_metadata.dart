// ============================================================================
// ARCHIVO: app_info_metadata.dart
// QUÉ HACE: Centraliza los metadatos del producto BuenTiempo, su licencia
//           corporativa y el generador de ficha técnica para portapapeles.
// CÓMO FUNCIONA: Expone constantes inmutables y `buildTechnicalSheet()` sin
//                dependencias de widgets Flutter ni datos personales privados.
// POR QUÉ: Aplica SRP (Clean Architecture - Domain), protege la privacidad del
//          autor y mantiene `app_info_modal.dart` < 199 líneas físicas.
// ============================================================================

import '../../../core/config/app_config.dart';

/// Fuente única de verdad para la ficha técnica de BuenTiempo.
abstract final class AppInfoMetadata {
  static const String productOwner = '${AppConfig.appName} Corporativo';
  static const String creationYear = '2026';
  static const String licenseType = 'Licencia Corporativa Privada';
  static const String storageModel = 'Local-First · Sincronización Segura';
  static const String supportChannel =
      'Mesa de Ayuda TI / Talento Humano de tu organización';

  /// Genera el resumen plano listo para copiar al portapapeles del sistema.
  static String buildTechnicalSheet() => '''
=== FICHA TÉCNICA ===
Aplicación: ${AppConfig.appName} v${AppConfig.appVersion}
Año: $creationYear
Licencia: $licenseType
Arquitectura: $storageModel
Soporte: $supportChannel
Derechos: © $creationYear ${AppConfig.appName}. Todos los derechos reservados.
''';
}
