// ============================================================================
// ARCHIVO: settings_widgets.dart
// QUÉ HACE: Primitivas reutilizables de Configuración en estilo iOS Liquid Glass
//           y Material Expressive (títulos, tarjetas translúcidas, filas y divisores).
// PARA QUÉ SIRVE: Unifica la estética y accesibilidad táctil (>= 48dp) de todas
//                 las secciones de `SettingsScreen`.
// CÓMO FUNCIONA: Usa `ClipRRect` + `BackdropFilter(14px)` sutil en `SettingsGroupCard`,
//                badges squircle tintados y `ConstrainedBox(minHeight: 48)`.
// POR QUÉ: Garantiza coherencia visual iOS/M3 sin bordes duros (< 199 líneas).
// ============================================================================

import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Encabezado tipográfico de sección en mayúsculas suaves estilo iOS.
class SettingsSectionTitle extends StatelessWidget {
  const SettingsSectionTitle(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
        child: Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.45,
            color: context.cTextSecondary,
          ),
        ),
      );
}

/// Contenedor agrupado Liquid Glass translúcido con desenfoque moderado.
class SettingsGroupCard extends StatelessWidget {
  const SettingsGroupCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF0E1B2E).withValues(alpha: 0.72)
                : context.cSurface.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : context.cBorder.withValues(alpha: 0.7),
              width: 0.6,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Fila interactiva de ajuste con objetivo táctil mínimo de 48dp e ícono squircle.
class SettingItemRow extends StatelessWidget {
  const SettingItemRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle = '',
    this.accentColor = const Color(0xFF007AFF),
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: isDark ? 0.22 : 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: accentColor, size: 17),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: context.cTextPrimary,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 1.5),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12.0,
                            color: context.cTextSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Divisor hairline de 0.5px alineado con el contenido de la fila.
class SettingsGroupDivider extends StatelessWidget {
  const SettingsGroupDivider({super.key});
  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, thickness: 0.5, indent: 56, color: context.cBorder);
}

/// Indicador de navegación lateral estándar para filas de configuración.
class SettingsChevron extends StatelessWidget {
  const SettingsChevron({super.key});
  @override
  Widget build(BuildContext context) => Icon(
        CupertinoIcons.chevron_forward,
        size: 15,
        color: context.isDark ? const Color(0xFF545458) : const Color(0xFFC7C7CC),
      );
}
