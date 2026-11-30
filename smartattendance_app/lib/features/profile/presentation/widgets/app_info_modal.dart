// ============================================================================
// ARCHIVO: app_info_modal.dart
// QUÉ HACE: Modal institucional oficial de "Acerca de BuenTiempo" con versión,
//           autoría técnica, licencia y canales de contacto directos.
// CÓMO FUNCIONA: Usa `showIosFloatingGlassSheet` y lee `AppInfoMetadata` con
//                tarjetas translúcidas iOS, filas adaptativas sin distorsión y
//                botonera inferior accesible de 48dp.
// POR QUÉ: Aplica Clean Architecture (Presentation), corrige distorsión de
//          ancho fijo en texto ampliado y cumple < 199 líneas físicas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/design_system/ios_floating_glass_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/app_info_metadata.dart';
import 'contact_tile.dart';

/// Despliega la hoja institucional "Acerca de BuenTiempo".
Future<void> showAppInfoModal(BuildContext context) {
  return showIosFloatingGlassSheet<void>(
    context: context,
    title: 'Información Institucional',
    subtitle: '${AppConfig.appName} · Versión ${AppInfoMetadata.creationYear}',
    child: const AppInfoModalContent(),
  );
}

/// Cuerpo scrollable de la ficha técnica institucional y canales de contacto.
class AppInfoModalContent extends StatelessWidget {
  const AppInfoModalContent({super.key});

  /// Copia la ficha técnica al portapapeles y notifica con feedback háptico.
  void _copyTechnicalSheet(BuildContext context) {
    Clipboard.setData(ClipboardData(text: AppInfoMetadata.buildTechnicalSheet()));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Ficha técnica copiada al portapapeles.'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
  }

  Widget _sectionTitle(String title, BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: context.cTextSecondary,
          ),
        ),
      );

  Widget _glassCard(BuildContext context, {required List<Widget> children}) {
    final isDark = context.isDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : context.cSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.09) : context.cBorder,
          width: 0.7,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  /// Fila clave-valor adaptativa sin cortes en texto ampliado.
  Widget _infoRow(String label, String value, BuildContext context, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 84, maxWidth: 112),
            child: Text(
              label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: context.cTextSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
                color: context.cTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.isDark ? AppColors.primaryDark : AppColors.primary;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final divider = Divider(height: 1, indent: 46, thickness: 0.5, color: context.cBorder);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottomInset + 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _glassCard(context, children: [
            Row(children: [
              Icon(CupertinoIcons.clock_fill, color: primary, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${AppConfig.appName} v${AppConfig.appVersion}',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: context.cTextPrimary)),
                  Text('Año de Creación: ${AppInfoMetadata.creationYear} · Local-First Core',
                      style: TextStyle(fontSize: 11.5, color: context.cTextSecondary)),
                ]),
              ),
            ]),
          ]),
          _sectionTitle('AUTORÍA Y DESARROLLO', context),
          _glassCard(context, children: [
            _infoRow('Creador:', AppInfoMetadata.creatorName, context, highlight: true),
            _infoRow('Firma:', AppInfoMetadata.creatorAlias, context),
            _infoRow('Perfil:', AppInfoMetadata.creatorRole, context),
          ]),
          _sectionTitle('PROPIEDAD Y LICENCIA', context),
          _glassCard(context, children: [
            _infoRow('Licencia:', AppInfoMetadata.licenseType, context),
            _infoRow('Copyright:', '© ${AppInfoMetadata.creationYear} ${AppInfoMetadata.creatorName} (${AppInfoMetadata.creatorAlias})', context),
            _infoRow('Modelo:', AppInfoMetadata.storageModel, context),
          ]),
          _sectionTitle('CANALES DE CONTACTO OFICIALES', context),
          _glassCard(context, children: [
            ContactTile(icon: CupertinoIcons.chat_bubble_2_fill, title: AppInfoMetadata.whatsapp.title, subtitle: AppInfoMetadata.whatsapp.subtitle, url: AppInfoMetadata.whatsapp.url),
            divider,
            ContactTile(icon: CupertinoIcons.mail_solid, title: AppInfoMetadata.email.title, subtitle: AppInfoMetadata.email.subtitle, url: AppInfoMetadata.email.url),
            divider,
            ContactTile(icon: CupertinoIcons.chevron_left_slash_chevron_right, title: AppInfoMetadata.github.title, subtitle: AppInfoMetadata.github.subtitle, url: AppInfoMetadata.github.url),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _copyTechnicalSheet(context),
                icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 15),
                label: const Text('Copiar Ficha', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: context.isDark
                      ? const Color(0xFF0A66C2)
                      : AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Cerrar', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
