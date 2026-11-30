// ============================================================================
// ARCHIVO: settings_legal_sheets.dart
// QUÉ HACE: Presenta los modales legales oficiales de BuenTiempo (Términos de
//           Servicio y Política de Privacidad) en hojas Liquid Glass limpias.
// CÓMO FUNCIONA: Reutiliza un único `LegalDocumentSheet` alimentado por
//                `SettingsLegalContent`, con `Expanded` para scroll sin cortes
//                y botón inferior anclado respetando `SafeArea`.
// POR QUÉ: Elimina duplicación (DRY), corrige altura/distorsión en pantallas
//          grandes o pequeñas y cumple estrictamente < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import '../../../../core/design_system/ios_floating_glass_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/settings_legal_content.dart';

/// Abre el modal oficial de Términos de Servicio y Licencia Propietaria.
void showLegalTermsModal(BuildContext context) =>
    _showLegalDocument(context, SettingsLegalContent.termsOfService());

/// Abre el modal oficial de Política de Privacidad y Habeas Data (Ley 1581).
void showPrivacyPolicyModal(BuildContext context) =>
    _showLegalDocument(context, SettingsLegalContent.privacyPolicy());

/// Despliega cualquier `LegalDocumentSpec` dentro de `showIosFloatingGlassSheet`.
void _showLegalDocument(BuildContext context, LegalDocumentSpec spec) {
  showIosFloatingGlassSheet<void>(
    context: context,
    title: spec.title,
    subtitle: spec.subtitle,
    child: LegalDocumentSheet(spec: spec),
  );
}

/// Hoja de lectura legal reutilizable con tarjetas translúcidas y cierre fijo.
class LegalDocumentSheet extends StatelessWidget {
  const LegalDocumentSheet({super.key, required this.spec});

  final LegalDocumentSpec spec;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // `Expanded` garantiza scroll fluido y ancla el botón al borde inferior.
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              itemCount: spec.clauses.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) => _LegalClauseCard(
                clause: spec.clauses[i],
                primary: primary,
                isDark: isDark,
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(
              backgroundColor: isDark ? const Color(0xFF0A66C2) : primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              spec.actionLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta editorial Liquid Glass para una cláusula legal numerada.
class _LegalClauseCard extends StatelessWidget {
  const _LegalClauseCard({
    required this.clause,
    required this.primary,
    required this.isDark,
  });

  final LegalClause clause;
  final Color primary;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : context.cSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.09) : context.cBorder,
          width: 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                child: Text(
                  clause.number,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  clause.title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.cTextPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 32),
            child: Text(
              clause.body,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.48,
                color: context.cTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
