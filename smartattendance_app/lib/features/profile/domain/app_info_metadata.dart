// ============================================================================
// ARCHIVO: app_info_metadata.dart
// QUÉ HACE: Centraliza los metadatos institucionales oficiales de BuenTiempo,
//           su autoría técnica y el generador de ficha para portapapeles.
// CÓMO FUNCIONA: Expone constantes inmutables y `buildTechnicalSheet()` sin
//                dependencias de widgets Flutter.
// POR QUÉ: Aplica SRP (Clean Architecture - Domain) y reduce `app_info_modal.dart`
//          por debajo del límite estricto de 199 líneas físicas.
// ============================================================================

import '../../../core/config/app_config.dart';

/// Especificación inmutable de un canal oficial de contacto.
class OfficialContactChannel {
  const OfficialContactChannel({
    required this.title,
    required this.subtitle,
    required this.url,
  });

  final String title;
  final String subtitle;
  final String url;
}

/// Fuente única de verdad para la ficha técnica oficial de BuenTiempo.
abstract final class AppInfoMetadata {
  static const String creatorName = 'Emmanuel Higuita';
  static const String creatorAlias = 'dev emm ai';
  static const String creatorRole =
      'Analista y Desarrollador de Software · Programador · QA';
  static const String creationYear = '2026';
  static const String licenseType =
      'Software Propietario / Licencia Privada Comercial';
  static const String storageModel = 'Local-First Inmutable · SQLite Seguro';

  static const OfficialContactChannel whatsapp = OfficialContactChannel(
    title: 'WhatsApp Oficial',
    subtitle: '+57 320 352 7283',
    url: 'https://wa.me/573203527283',
  );

  static const OfficialContactChannel email = OfficialContactChannel(
    title: 'Correo Electrónico (Gmail)',
    subtitle: 'eememeai@gmail.com',
    url: 'mailto:eememeai@gmail.com',
  );

  static const OfficialContactChannel github = OfficialContactChannel(
    title: 'GitHub y Repositorio',
    subtitle: 'github.com/emmahiguita',
    url: 'https://github.com/emmahiguita',
  );

  /// Genera el resumen plano listo para copiar al portapapeles del sistema.
  static String buildTechnicalSheet() => '''
=== FICHA TÉCNICA OFICIAL ===
Aplicación: ${AppConfig.appName} v${AppConfig.appVersion}
Año de Creación: $creationYear
Creador: $creatorName ($creatorAlias)
Perfil: $creatorRole
Licencia: $licenseType
Derechos: © $creationYear $creatorName. Todos los derechos reservados.
WhatsApp: ${whatsapp.subtitle} (${whatsapp.url})
Correo: ${email.subtitle}
GitHub: ${github.url}
''';
}
