// ============================================================================
// ARCHIVO: profile_widgets.dart
// QUÉ HACE: Presenta expediente y acciones de perfil como filas iOS compactas.
// CÓMO FUNCIONA: Coloca divisor superior e inferior de 0.5px por sección y
//                reduce el padding vertical (9px) para evitar huecos amplios.
// POR QUÉ: Logra una estética iOS limpia y uniforme (< 95 líneas).
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

class ProfileSection extends StatelessWidget {
  const ProfileSection({
    super.key,
    required this.header,
    required this.children,
  });

  final String header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 14, bottom: 6),
          child: Text(
            header,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: context.cTextSecondary,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: context.cSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.cBorder, width: 0.6),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.035),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1)
                  Divider(
                    height: 1,
                    thickness: 0.5,
                    indent: 44,
                    color: context.cBorder,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class ProfileInfoRow extends StatelessWidget {
  const ProfileInfoRow(this.icon, this.label, this.value, {super.key});
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: context.cTextSecondary),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(fontSize: 14, color: context.cTextSecondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: context.cTextPrimary,
                ),
              ),
            ),
          ],
        ),
      );
}

class ProfileActionRow extends StatelessWidget {
  const ProfileActionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final errColor = context.isDark ? AppColors.errorDark : AppColors.error;
    final fg = destructive ? errColor : context.cTextPrimary;
    final iconColor = destructive ? errColor : context.cTextSecondary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 19),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                ),
              ),
            ),
            trailing ??
                Icon(
                  CupertinoIcons.chevron_forward,
                  color: context.cTextSecondary,
                  size: 15,
                ),
          ],
        ),
      ),
    );
  }
}

/// Píldora discreta de rol operativo en la cabecera del perfil.
class ProfileRoleBadge extends StatelessWidget {
  const ProfileRoleBadge({super.key, required this.isAdmin});
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final accent = isAdmin ? const Color(0xFF1D64C2) : context.cTextSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isAdmin ? 'Administrador' : 'Colaborador',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isAdmin ? const Color(0xFF1D64C2) : context.cTextSecondary,
        ),
      ),
    );
  }
}
