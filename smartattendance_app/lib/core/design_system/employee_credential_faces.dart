// ============================================================================
// ARCHIVO: employee_credential_faces.dart
// QUÉ HACE: Re-exporta la cara frontal y define la cara posterior de la
//           credencial digital corporativa del colaborador.
// PARA QUÉ SIRVE: Mantiene compatibilidad de importación con `employee_credential_card.dart`.
// CÓMO FUNCIONA: Reutiliza `credentialBoxDecoration` y renderiza datos laborales.
// POR QUÉ: Cumple SRP y mantiene cada archivo por debajo de 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'employee_credential_front.dart';

export 'employee_credential_front.dart';

/// Cara posterior de la credencial con información laboral y validez.
class EmployeeCredentialBackFace extends StatelessWidget {
  const EmployeeCredentialBackFace({
    super.key,
    required this.companyName,
    required this.department,
    required this.employeeId,
    required this.credentialStatus,
  });

  final String companyName, department, employeeId, credentialStatus;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 380),
      padding: const EdgeInsets.all(AppDesignTokens.space20),
      decoration: credentialBoxDecoration(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('INFORMACIÓN LABORAL', style: TextStyle(color: context.cTextSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: AppColors.systemBlue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
              child: Text(credentialStatus, style: const TextStyle(color: AppColors.systemBlue, fontSize: 10, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          _infoRow(context, 'Empresa', companyName),
          const SizedBox(height: 8),
          _infoRow(context, 'Área / Dpto', department),
          const SizedBox(height: 8),
          _infoRow(context, 'Identificación', employeeId),
          const SizedBox(height: 8),
          _infoRow(context, 'Emisión', 'Enero 2026'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: context.cBackgroundSecondary, borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              Icon(Icons.shield_outlined, size: 16, color: context.cTextSecondary),
              const SizedBox(width: 8),
              Expanded(child: Text('Esta credencial es de uso estrictamente laboral y no almacena datos biométricos privados.', style: TextStyle(color: context.cTextSecondary, fontSize: 11))),
            ]),
          ),
          const SizedBox(height: 12),
          const Align(
            alignment: Alignment.centerRight,
            child: Text('Toca para volver al frente', style: TextStyle(color: AppColors.primary, fontSize: 11.5, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(BuildContext context, String label, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: context.cTextSecondary, fontSize: 12.5)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(color: context.cTextPrimary, fontSize: 12.5, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
}
