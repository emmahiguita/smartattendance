// ============================================================================
// ARCHIVO: login_role_toggle.dart
// QUÉ HACE: Selector segmentado iOS Liquid Glass + Material Expressive para
//           elegir el perfil de acceso (Colaborador vs Administrador).
// PARA QUÉ SIRVE: Permite visualizar con claridad el modo de ingreso antes de
//                 autenticar sin mezclar familias de íconos ni bordes duros.
// CÓMO FUNCIONA: Usa `CupertinoIcons` consistentes, píldora animada con
//                gradiente azul real / cristal y objetivo táctil >= 48dp.
// POR QUÉ: Garantiza coherencia visual y accesibilidad (< 199 líneas).
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme.dart';

/// Perfiles de acceso seleccionables en la tarjeta de inicio de sesión.
enum LoginRole { user, admin }

/// Selector segmentado estilo cápsula Liquid Glass para elegir rol de ingreso.
class LoginRoleToggle extends StatelessWidget {
  const LoginRoleToggle({
    super.key,
    required this.selectedRole,
    required this.onRoleChanged,
  });

  final LoginRole selectedRole;
  final ValueChanged<LoginRole> onRoleChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final primaryColor = context.cPrimary;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF0A1629).withValues(alpha: 0.72)
            : const Color(0xFFE6EEF8).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            Expanded(
              child: _RolePillButton(
                role: LoginRole.user,
                label: 'Usuario',
                subtitle: 'Colaborador',
                icon: CupertinoIcons.person_fill,
                isActive: selectedRole == LoginRole.user,
                primaryColor: primaryColor,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onRoleChanged(LoginRole.user);
                },
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _RolePillButton(
                role: LoginRole.admin,
                label: 'Administrador',
                subtitle: 'Rango Superior',
                icon: CupertinoIcons.shield_lefthalf_fill,
                isActive: selectedRole == LoginRole.admin,
                primaryColor: primaryColor,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onRoleChanged(LoginRole.admin);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botón segmentado individual con animación suave y altura táctil accesible.
class _RolePillButton extends StatelessWidget {
  const _RolePillButton({
    required this.role,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.isActive,
    required this.primaryColor,
    required this.onTap,
  });

  final LoginRole role;
  final String label;
  final String subtitle;
  final IconData icon;
  final bool isActive;
  final Color primaryColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final activeBg = isDark
        ? primaryColor.withValues(alpha: 0.30)
        : Colors.white.withValues(alpha: 0.96);

    return Semantics(
      button: true,
      selected: isActive,
      label: '$label, $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 210),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              decoration: BoxDecoration(
                color: isActive ? activeBg : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: (isDark ? primaryColor : Colors.black)
                              .withValues(alpha: isDark ? 0.24 : 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: isActive ? primaryColor : context.cTextSecondary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isActive ? FontWeight.w700 : FontWeight.w500,
                            color: isActive
                                ? context.cTextPrimary
                                : context.cTextSecondary,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w500,
                            color: isActive ? primaryColor : context.cGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
