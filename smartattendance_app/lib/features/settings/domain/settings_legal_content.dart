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
        subtitle: '${AppConfig.appName} v${AppConfig.appVersion} · Condiciones de Uso',
        actionLabel: 'Entendido',
        clauses: [
          LegalClause(
            number: '1',
            title: 'Titularidad y Propiedad Intelectual',
            body:
                '${AppConfig.appName} es un software propietario protegido bajo '
                'leyes de derechos de autor y propiedad intelectual. Queda '
                'prohibida su descompilación, ingeniería inversa, copia o '
                'distribución no autorizada.',
          ),
          LegalClause(
            number: '2',
            title: 'Licencia de Uso Corporativo',
            body:
                'Se concede a la organización licenciataria una licencia de uso '
                'corporativo para el control de jornada laboral, validación de '
                'geocercas y gestión operativa de cuadrillas.',
          ),
          LegalClause(
            number: '3',
            title: 'Uso Personal e Intransferible',
            body:
                'Cada colaborador es responsable de la custodia de sus '
                'credenciales de acceso. La marcación de asistencia debe '
                'realizarse de forma presencial y personal en las zonas y '
                'horarios asignados.',
          ),
          LegalClause(
            number: '4',
            title: 'Disponibilidad y Modo Offline',
            body:
                'Ante ausencia de conectividad, las marcaciones se almacenan de '
                'forma protegida en el dispositivo y se sincronizan de manera '
                'segura con el servidor institucional al restablecerse la red.',
          ),
          LegalClause(
            number: '5',
            title: 'Jurisdicción y Vigencia',
            body:
                'Los presentes términos se rigen bajo las leyes vigentes de la '
                'República de Colombia. Año ${AppConfig.appYear}.',
          ),
        ],
      );

  /// Construye la especificación oficial de Política de Privacidad y Habeas Data.
  static LegalDocumentSpec privacyPolicy() => const LegalDocumentSpec(
        title: 'Política de Privacidad',
        subtitle: 'Protección de Datos Personales · Ley 1581 de 2012',
        actionLabel: 'Cerrar',
        clauses: [
          LegalClause(
            number: '1',
            title: 'Responsable del Tratamiento',
            body:
                'La organización empleadora autorizada es la responsable del '
                'tratamiento de los datos personales del personal en '
                'cumplimiento de la Ley 1581 de 2012 y el Decreto 1377 de 2013.',
          ),
          LegalClause(
            number: '2',
            title: 'Datos Recolectados y Finalidad Laboral',
            body:
                'Se recopilan datos de identificación (nombre, cédula, cargo), '
                'fotografía facial de marcación y coordenadas GPS, con la '
                'finalidad exclusiva de controlar la asistencia, validar la '
                'presencia en sitio y liquidar jornada y horas extras.',
          ),
          LegalClause(
            number: '3',
            title: 'Datos Biométricos Sensibles',
            body:
                'La fotografía facial capturada constituye un dato biométrico '
                'sensible. Se valida en el dispositivo y se transmite de forma '
                'segura al servidor institucional autorizado únicamente para '
                'auditoría laboral. No se vende ni comparte con terceros.',
          ),
          LegalClause(
            number: '4',
            title: 'Geolocalización Puntual (Sin Rastreo Continuo)',
            body:
                'La ubicación GPS se consulta únicamente en el instante de '
                'realizar una marcación o validar la geocerca asignada. '
                '${AppConfig.appName} no realiza rastreo continuo en segundo '
                'plano fuera de la operación autorizada.',
          ),
          LegalClause(
            number: '5',
            title: 'Conservación y Derechos ARCO',
            body:
                'Los registros se conservan durante el tiempo exigido por la '
                'normativa laboral vigente. Para consultar, actualizar, '
                'rectificar o suprimir sus datos, el titular debe dirigirse al '
                'área de Talento Humano o al Oficial de Privacidad de su '
                'organización.',
          ),
        ],
      );
}
