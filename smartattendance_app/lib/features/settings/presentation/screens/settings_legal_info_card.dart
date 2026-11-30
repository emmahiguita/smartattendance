// ============================================================================
// ARCHIVO: settings_legal_info_card.dart
// QUÉ HACE: Renderiza la sección "Información y Legal" en Configuración con
//           subtítulos directos y acceso a modales oficiales.
// PARA QUÉ SIRVE: Separa la información institucional y legal del mantenimiento
//                 de caché, eliminando texto redundante.
// CÓMO FUNCIONA: Muestra Acerca de, Términos de Servicio y Privacidad dentro
//                de `SettingsGroupCard` con filas accesibles (>= 50dp).
// POR QUÉ: Cumple SRP, simplicidad profesional y < 199 líneas físicas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import '../../../../core/config/app_config.dart';
import '../../../profile/presentation/widgets/app_info_modal.dart';
import 'settings_legal_sheets.dart';
import 'settings_widgets.dart';

/// Grupo depurado de información institucional y documentos legales.
class SettingsLegalInfoCard extends StatelessWidget {
  const SettingsLegalInfoCard({
    super.key,
    required this.appVersion,
  });

  final String appVersion;

  @override
  Widget build(BuildContext context) {
    return SettingsGroupCard(
      children: [
        SettingItemRow(
          icon: CupertinoIcons.info_circle_fill,
          accentColor: const Color(0xFF007AFF),
          title: 'Acerca de ${AppConfig.appName}',
          subtitle: 'v$appVersion · dev emm ai',
          trailing: const SettingsChevron(),
          onTap: () => showAppInfoModal(context),
        ),
        const SettingsGroupDivider(),
        SettingItemRow(
          icon: CupertinoIcons.doc_text_fill,
          accentColor: const Color(0xFF5856D6),
          title: 'Términos de Servicio',
          subtitle: 'Licencia y condiciones de uso',
          trailing: const SettingsChevron(),
          onTap: () => showLegalTermsModal(context),
        ),
        const SettingsGroupDivider(),
        SettingItemRow(
          icon: CupertinoIcons.shield_lefthalf_fill,
          accentColor: const Color(0xFF34C759),
          title: 'Privacidad y Habeas Data',
          subtitle: 'Ley 1581 · Biometría y GPS',
          trailing: const SettingsChevron(),
          onTap: () => showPrivacyPolicyModal(context),
        ),
      ],
    );
  }
}
