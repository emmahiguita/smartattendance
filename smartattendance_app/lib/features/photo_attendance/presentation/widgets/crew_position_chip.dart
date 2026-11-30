// ============================================================================
// ARCHIVO: crew_position_chip.dart
// QUÉ HACE: Renderiza cada chip de puesto en "Nuevo Equipo" con selección y
//           acciones inline de corregir (editar) y quitar (eliminar) para
//           puestos personalizados, junto con sus cuadros de diálogo iOS.
// CÓMO FUNCIONA: Muestra un chip seleccionable; si `canManage` es true,
//                despliega botones táctiles de lápiz y × que abren modales
//                `CupertinoAlertDialog` para corregir o quitar el puesto.
// POR QUÉ: Mantiene `crew_positions_section.dart` limpio (< 200 líneas) y da
//          visibilidad inmediata para corregir errores al crear puestos.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// QUÉ HACE: Diálogo M3 para crear un nuevo puesto personalizado.
Future<String?> promptCreatePositionDialog(BuildContext context) {
  return AppDialogs.promptText(
    context,
    title: 'Crear Nuevo Puesto',
    hintText: 'Ej. Operador de Planta, Fontanero…',
    confirmLabel: 'Crear Puesto',
    icon: Icons.badge_outlined,
  );
}

/// QUÉ HACE: Diálogo M3 para corregir el nombre de un puesto ya creado.
Future<String?> promptEditPositionDialog(
    BuildContext context, String currentName) async {
  final result = await AppDialogs.promptText(
    context,
    title: 'Corregir Puesto',
    initialValue: currentName,
    hintText: 'Nombre del puesto',
    confirmLabel: 'Guardar',
    icon: Icons.edit_outlined,
  );
  if (result == null || result == currentName.trim()) return null;
  return result;
}

/// QUÉ HACE: Diálogo M3 de confirmación para quitar un puesto personalizado.
Future<bool> confirmDeletePositionDialog(
    BuildContext context, String positionName) {
  return AppDialogs.confirm(
    context,
    title: 'Quitar Puesto',
    message:
        '¿Deseas quitar el puesto "$positionName" de los puestos creados?',
    confirmLabel: 'Quitar',
    isDestructive: true,
    icon: Icons.delete_outline_rounded,
  );
}

class CrewPositionChip extends StatelessWidget {
  const CrewPositionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.isDark,
    required this.canManage,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  final String label;
  final bool selected;
  final bool isDark;
  final bool canManage;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark
        ? AppColors.primary.withValues(alpha: 0.24)
        : const Color(0xFF003882);
    const activeFg = Colors.white;
    final fg = selected ? activeFg : context.cTextPrimary;
    final actionColor = selected
        ? activeFg.withValues(alpha: 0.82)
        : context.cTextSecondary;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        color: selected ? activeBg : context.cBackground,
        borderRadius: BorderRadius.circular(8),
        border: selected
            ? null
            : Border.all(
                color: context.cBorder,
                width: 0.6,
              ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(10, 5, canManage ? 6 : 10, 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.circle,
                    size: 13,
                    color: selected
                        ? (isDark ? AppColors.success : Colors.white)
                        : context.cTextSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (canManage) ...[
            Container(
              width: 0.6,
              height: 14,
              color: actionColor.withValues(alpha: 0.35),
            ),
            Tooltip(
              message: 'Corregir puesto',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  child: Icon(CupertinoIcons.pencil, size: 13, color: actionColor),
                ),
              ),
            ),
            Tooltip(
              message: 'Quitar puesto',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onDelete,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(2, 5, 8, 5),
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 13.5,
                    color: selected ? AppColors.systemRed : AppColors.systemRed.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
