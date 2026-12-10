// ============================================================================
// ARCHIVO: employee_credential_card.dart
// QUÉ HACE: Credencial corporativa interactiva con rotación 3D y botón
//           accesible de giro entre cara frontal y posterior.
// PARA QUÉ SIRVE: Presenta identidad laboral verificada del colaborador.
// CÓMO FUNCIONA: Compone `PerspectiveFlipCard` con `EmployeeCredentialFrontFace`
//                y `EmployeeCredentialBackFace` manteniendo estado de giro.
// POR QUÉ: Aplica SRP, accesibilidad >= 48dp y límite < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'employee_credential_faces.dart';

/// Credencial corporativa del empleado con rotación 3D (`PerspectiveFlipCard`).
class EmployeeCredentialCard extends StatefulWidget {
  final String employeeName;
  final String employeeId;
  final String role;
  final String department;
  final String companyName;
  final String? photoPath;
  final bool isActive;
  final String credentialStatus;
  final String heroTag;
  final VoidCallback? onHeroTap;

  const EmployeeCredentialCard({
    super.key,
    required this.employeeName,
    required this.employeeId,
    required this.role,
    this.department = 'Operaciones',
    this.companyName = 'BuenTiempo',
    this.photoPath,
    this.isActive = true,
    this.credentialStatus = 'VIGENTE',
    this.heroTag = 'employee-credential-hero',
    this.onHeroTap,
  });

  @override
  State<EmployeeCredentialCard> createState() => _EmployeeCredentialCardState();
}

class _EmployeeCredentialCardState extends State<EmployeeCredentialCard> {
  final GlobalKey<PerspectiveFlipCardState> _flipKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PerspectiveFlipCard(
          key: _flipKey,
          front: EmployeeCredentialFrontFace(
            employeeName: widget.employeeName,
            employeeId: widget.employeeId,
            role: widget.role,
            companyName: widget.companyName,
            isActive: widget.isActive,
            heroTag: widget.heroTag,
            photoPath: widget.photoPath,
          ),
          back: EmployeeCredentialBackFace(
            companyName: widget.companyName,
            department: widget.department,
            employeeId: widget.employeeId,
            credentialStatus: widget.credentialStatus,
          ),
          duration: AppDesignTokens.durationFlip,
        ),
        const SizedBox(height: 8),
        Semantics(
          label: 'Girar credencial corporativa',
          child: TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, AppDesignTokens.minTouchTargetSize),
            ),
            onPressed: () => _flipKey.currentState?.flip(),
            icon: const Icon(Icons.flip_camera_android_rounded, size: 18),
            label: const Text('Girar credencial (Frente / Reverso)'),
          ),
        ),
      ],
    );
  }
}
