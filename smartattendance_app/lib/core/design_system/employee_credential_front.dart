// ============================================================================
// ARCHIVO: employee_credential_front.dart
// QUÉ HACE: Renderiza la cara frontal de la credencial digital corporativa
//           (logo, estado ACTIVO/INACTIVO, foto con Hero, nombre, cargo e ID).
// PARA QUÉ SIRVE: Desacopla la cara frontal de `employee_credential_card.dart`.
// CÓMO FUNCIONA: Usa `credentialBoxDecoration` compartido y avatar local.
// POR QUÉ: Cumple SRP y mantiene todos los archivos < 199 líneas físicas.
// ============================================================================

import 'dart:io';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Decoración compartida entre cara frontal y posterior de la credencial.
BoxDecoration credentialBoxDecoration(BuildContext context) {
  final isDark = context.isDark;
  return BoxDecoration(
    color: context.cSurface,
    borderRadius: BorderRadius.circular(AppDesignTokens.radiusPanel),
    border: Border.all(
      color: context.cBorder.withValues(alpha: isDark ? 0.6 : 0.8),
      width: AppDesignTokens.borderWidth,
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

/// Cara frontal de la credencial digital del empleado.
class EmployeeCredentialFrontFace extends StatelessWidget {
  const EmployeeCredentialFrontFace({
    super.key,
    required this.employeeName,
    required this.employeeId,
    required this.role,
    required this.companyName,
    required this.isActive,
    required this.heroTag,
    this.photoPath,
  });

  final String employeeName, employeeId, role, companyName, heroTag;
  final bool isActive;
  final String? photoPath;

  Widget _avatar() {
    final path = photoPath;
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
          child: Image.file(
            file,
            width: 78,
            height: 94,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _fallbackAvatar(),
          ),
        );
      }
    }
    return _fallbackAvatar();
  }

  Widget _fallbackAvatar() {
    final initials = employeeName.isNotEmpty
        ? employeeName.trim().split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join()
        : '?';
    return Container(
      width: 78,
      height: 94,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Center(
        child: Text(initials, style: const TextStyle(color: AppColors.primary, fontSize: 26, fontWeight: FontWeight.w700)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = isActive ? AppColors.systemGreen : AppColors.systemRed;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 380),
      padding: const EdgeInsets.all(AppDesignTokens.space20),
      decoration: credentialBoxDecoration(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(6)),
              child: const Icon(Icons.badge_rounded, color: Colors.white, size: 17),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  companyName.toUpperCase(),
                  style: TextStyle(color: context.cTextSecondary, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.8),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text('CREDENCIAL DIGITAL DE ASISTENCIA', style: TextStyle(color: context.cTextPrimary, fontSize: 11.5, fontWeight: FontWeight.w600)),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
                border: Border.all(color: statusColor.withValues(alpha: 0.4)),
              ),
              child: Text(isActive ? 'ACTIVO' : 'INACTIVO', style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: AppDesignTokens.space16),
          const Divider(height: 1),
          const SizedBox(height: AppDesignTokens.space16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Hero(tag: '$heroTag-avatar', child: _avatar()),
            const SizedBox(width: AppDesignTokens.space16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(employeeName, style: AppDesignTokens.title(color: context.cTextPrimary, fontSize: 17), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(role.isNotEmpty ? role : 'Colaborador', style: const TextStyle(color: AppColors.primary, fontSize: 13.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: context.cBackgroundSecondary, borderRadius: BorderRadius.circular(6)),
                  child: Text('ID: $employeeId', style: TextStyle(color: context.cTextPrimary, fontSize: 12, fontWeight: FontWeight.w600, fontFeatures: AppDesignTokens.tabularFigures)),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: AppDesignTokens.space16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.touch_app_outlined, size: 14, color: context.cTextSecondary),
                const SizedBox(width: 4),
                Text('Toca para ver reverso', style: TextStyle(color: context.cTextSecondary, fontSize: 11)),
              ]),
              Text('VÁLIDO 2026', style: TextStyle(color: context.cTextSecondary, fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
            ],
          ),
        ],
      ),
    );
  }
}
