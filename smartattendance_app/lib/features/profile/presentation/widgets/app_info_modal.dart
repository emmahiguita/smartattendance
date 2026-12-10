// ============================================================================
// ARCHIVO: app_info_modal.dart
// QUÉ HACE: Modal "Acerca de BuenTiempo" con versión, licencia corporativa,
//           modelo de almacenamiento y canal de soporte organizacional.
// CÓMO FUNCIONA: Usa `showIosFloatingGlassSheet` y lee `AppInfoMetadata` con
//                tarjetas translúcidas iOS, filas adaptativas sin distorsión y
//                botonera inferior accesible de 48dp.
// POR QUÉ: Aplica Clean Architecture (Presentation), evita exponer datos
//          personales del desarrollador y cumple < 199 líneas físicas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/design_system/ios_floating_glass_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/app_info_metadata.dart';

/// Despliega la hoja "Acerca de BuenTiempo".
Future<void> showAppInfoModal(BuildContext context) {
  return showIosFloatingGlassSheet<void>(
    context: context,
    title: 'Acerca de ${AppConfig.appName}',
    subtitle: '${AppConfig.appName} · v${AppConfig.appVersion}',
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
        padding: const EdgeInsets.only(top: 18, bottom: 6),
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

  /// Fila clave-valor adaptativa sin cortes en texto ampliado.
  Widget _infoRow(String label, String value, BuildContext context, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 84, maxWidth: 112),
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: context.cTextSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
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
    final divider = Divider(height: 1, thickness: 0.5, color: context.cBorder);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Icon(CupertinoIcons.clock_fill, color: primary, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${AppConfig.appName} v${AppConfig.appVersion}',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: context.cTextPrimary)),
                Text('Edición ${AppInfoMetadata.creationYear} · Control de Asistencia',
                    style: TextStyle(fontSize: 12, color: context.cTextSecondary)),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          divider,
          _sectionTitle('DETALLES DEL SISTEMA', context),
          _infoRow('Aplicación:', AppInfoMetadata.productOwner, context, highlight: true),
          _infoRow('Modelo:', AppInfoMetadata.storageModel, context),
          _infoRow('Año:', AppInfoMetadata.creationYear, context),
          const SizedBox(height: 10),
          divider,
          _sectionTitle('SOPORTE Y ATENCIÓN', context),
          _infoRow('Canal oficial:', AppInfoMetadata.supportChannel, context),
          const SizedBox(height: 22),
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
