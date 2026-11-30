// ============================================================================
// ARCHIVO: settings_legal_content.dart
// QUÉ HACE: Define las entidades inmutables y el contenido oficial de los
//           documentos legales de BuenTiempo (Términos de Servicio y Política
//           de Privacidad / Habeas Data Ley 1581 de 2012).
// CÓMO FUNCIONA: Centraliza cláusulas tipadas (`LegalClause`, `LegalDocumentSpec`)
//                separadas de la capa visual Flutter.
// POR QUÉ: Aplica Clean Architecture (Domain) y SOLID (SRP/OCP), eliminando
//          duplicación en `settings_legal_sheets.dart` (< 120 líneas físicas).
// ============================================================================

import '../../../core/config/app_config.dart';

/// Cláusula numerada inmutable de un documento legal institucional.
class LegalClause {
  const LegalClause({
    required this.number,
    required this.title,
    required this.body,
  });

  final String number;
  final String title;
  final String body;
}

/// Especificación completa de un documento legal renderizable en hoja modal.
class LegalDocumentSpec {
  const LegalDocumentSpec({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.clauses,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final List<LegalClause> clauses;
}

/// Fuente única de verdad para Términos de Servicio y Política de Privacidad.
abstract final class SettingsLegalContent {
  /// Construye la especificación oficial de Términos de Servicio.
  static LegalDocumentSpec termsOfService() => const LegalDocumentSpec(
        title: 'Términos de Servicio',
        subtitle: '${AppConfig.appName} v${AppConfig.appVersion} · Licencia Privada',
        actionLabel: 'Entendido y Aceptar',
        clauses: [
          LegalClause(
            number: '1',
            title: 'Titularidad y Propiedad Intelectual',
            body:
                '${AppConfig.appName} es un software de propiedad exclusiva de '
                'Emmanuel Higuita (dev emm ai), protegido bajo leyes de derechos '
                'de autor y propiedad intelectual. Queda prohibida su '
                'descompilación, ingeniería inversa, copia o distribución no '
                'autorizada.',
          ),
          LegalClause(
            number: '2',
            title: 'Licencia de Uso Institucional',
            body:
                'Se concede a la organización licenciataria una licencia de uso '
                'corporativo en ${AppConfig.companyName} para el control de '
                'jornada laboral, geocercas satelitales y gestión operativa de '
                'cuadrillas.',
          ),
          LegalClause(
            number: '3',
            title: 'Uso Personal e Intransferible',
            body:
                'Cada colaborador es responsable de la veracidad y custodia de '
                'su credencial biométrica. La marcación de asistencia debe ser '
                'realizada de forma presencial y personal en los puntos '
                'asignados.',
          ),
          LegalClause(
            number: '4',
            title: 'Arquitectura Local-First y Disponibilidad',
            body:
                'El sistema almacena registros de manera inmutable en base de '
                'datos local cifrada (SQLite Seguro). La operación continuará '
                'sin interrupciones aun ante desconexión de red.',
          ),
          LegalClause(
            number: '5',
            title: 'Jurisdicción y Vigencia',
            body:
                'Los presentes términos se rigen bajo las leyes de la República '
                'de Colombia. Año 2026.',
          ),
        ],
      );

  /// Construye la especificación oficial de Política de Privacidad y Habeas Data.
  static LegalDocumentSpec privacyPolicy() => const LegalDocumentSpec(
        title: 'Política de Privacidad',
        subtitle: 'Protección de Datos Personales · Ley 1581 de 2012',
        actionLabel: 'Cerrar Política',
        clauses: [
          LegalClause(
            number: '1',
            title: 'Responsable del Tratamiento',
            body:
                'La plataforma ${AppConfig.appName} y la organización autorizada '
                'tratan los datos del personal en cumplimiento de la Ley 1581 de '
                '2012 y normas de Habeas Data.',
          ),
          LegalClause(
            number: '2',
            title: 'Finalidad Exclusiva Laboral',
            body:
                'La información de documento, nombre, foto biométrica y '
                'coordenadas se recopila estrictamente para el registro de '
                'asistencia, liquidación de jornada y horas extras.',
          ),
          LegalClause(
            number: '3',
            title: 'Privacidad de Biometría Facial',
            body:
                'La fotografía de marcación se procesa localmente en el '
                'dispositivo para verificar liveness e identidad. No se '
                'comercializa, comparte ni transfiere a bases de datos '
                'comerciales de terceros.',
          ),
          LegalClause(
            number: '4',
            title: 'Geolocalización Just-in-Time (Cero Rastreo Pasivo)',
            body:
                'El sensor GPS se consulta únicamente durante la fracción de '
                'segundo que toma validar la marcación en la geocerca. '
                'BuenTiempo no realiza rastreo en segundo plano ni invasión a '
                'la intimidad.',
          ),
          LegalClause(
            number: '5',
            title: 'Canales de Atención y Derechos ARCO',
            body:
                'Para consultar, actualizar o solicitar rectificación de datos, '
                'el titular puede contactar a: eememeai@gmail.com o a través '
                'del canal oficial de WhatsApp +57 320 352 7283.',
          ),
        ],
      );
}
