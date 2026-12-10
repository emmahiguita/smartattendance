// ============================================================================
// ARCHIVO: worker_assignment_pickers.dart
// QUÉ HACE: Selectores flotantes iOS Liquid Glass para Puesto/Rol, Equipo,
//           Plantilla de Horario y Horas Extras del colaborador.
// PARA QUÉ SIRVE: Desacopla los menús de selección de `worker_assignment_dialog.dart`.
// CÓMO FUNCIONA: Expone funciones `Future<T?>` sobre `showIosGlassFloatingMenu`
//                y el widget reutilizable `WorkerAssignmentRowPicker`.
// POR QUÉ: Cumple SRP y mantiene `worker_assignment_dialog.dart` < 199 líneas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/design_system/ios_floating_glass_sheet.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/roles.dart';
import '../domain/shift_template.dart';
import '../domain/work_schedule.dart';

/// Selector flotante de puesto/rol respetando jerarquía RBAC.
Future<String?> pickWorkerRoleSheet(
  BuildContext context, {
  required bool isStrictAdmin,
  required List<String> customPositions,
}) {
  final positions = AppRoles.allowedAssignableRoles(
    isStrictAdminUser: isStrictAdmin,
    customPositions: customPositions,
  );
  return showIosGlassFloatingMenu<String>(
    context: context,
    title: 'Puesto y Nivel de Permisos',
    subtitle: 'Selecciona Operador, Colaborador, Operario u otro puesto',
    actions: [
      for (final pos in positions)
        IosGlassAction<String>(
          label: pos,
          subtitle: AppRoles.descriptionFor(pos),
          value: pos,
          icon: AppRoles.isStrictAdmin(pos)
              ? Icons.manage_accounts_rounded
              : (AppRoles.isSupervisorOrManager(pos) ? Icons.engineering_rounded : CupertinoIcons.person_fill),
        ),
    ],
  );
}

/// Selector flotante de cuadrilla/equipo (incluye sentinel `-1` para crear).
Future<int?> pickWorkerTeamSheet(
  BuildContext context, {
  required List<Map<String, Object?>> teams,
}) {
  return showIosGlassFloatingMenu<int?>(
    context: context,
    title: 'Equipo y Geocerca',
    subtitle: 'Selecciona la cuadrilla o crea una nueva',
    actions: [
      const IosGlassAction<int?>(
        label: 'Sin equipo asignado (Zona Libre)',
        value: null,
        icon: CupertinoIcons.clear_circled,
      ),
      for (final t in teams)
        IosGlassAction<int?>(
          label: t['name'] as String,
          subtitle: t['zone_name'] != null ? '${t['zone_name']} · ${t['zone_address'] ?? ''}' : 'Sin sitio asignado',
          value: t['id'] as int,
          icon: CupertinoIcons.person_2_fill,
        ),
      const IosGlassAction<int?>(
        label: '+ Crear Nuevo Equipo con Puestos y Sitio…',
        value: -1,
        icon: CupertinoIcons.add_circled_solid,
      ),
    ],
  );
}

/// Selector flotante de plantilla de horario laboral.
Future<WorkSchedule?> pickWorkerScheduleSheet(
  BuildContext context, {
  required List<ShiftTemplate> templates,
  required int overtimeMinutes,
}) {
  return showIosGlassFloatingMenu<WorkSchedule?>(
    context: context,
    title: 'Horario Pactado',
    subtitle: 'Selecciona la plantilla de turno',
    actions: [
      for (final t in templates)
        IosGlassAction<WorkSchedule?>(
          label: t.name,
          subtitle: t.timeFormattedDual,
          value: t.toSchedule().copyWith(assignedOvertimeMinutes: overtimeMinutes),
          icon: CupertinoIcons.clock,
        ),
      const IosGlassAction<WorkSchedule?>(
        label: 'Sin horario fijo',
        subtitle: 'Horario flexible',
        value: null,
        icon: CupertinoIcons.slash_circle,
        isDestructive: true,
      ),
    ],
  );
}

/// Selector flotante de horas extras asignadas.
Future<int?> pickWorkerOvertimeSheet(BuildContext context) {
  const opts = [
    (0, 'Sin horas extras'),
    (60, '+1 Hora Extra asignada'),
    (120, '+2 Horas Extras asignadas'),
    (180, '+3 Horas Extras asignadas'),
    (240, '+4 Horas Extras asignadas'),
  ];
  return showIosGlassFloatingMenu<int>(
    context: context,
    title: 'Horas Extras Asignadas',
    subtitle: 'Se contabilizan al cumplir el horario o marcar salida de extras',
    actions: [
      for (final o in opts)
        IosGlassAction<int>(label: o.$2, value: o.$1, icon: CupertinoIcons.bolt_badge_a_fill),
    ],
  );
}

/// Fila interactiva iOS para mostrar y abrir un selector de asignación.
class WorkerAssignmentRowPicker extends StatelessWidget {
  const WorkerAssignmentRowPicker({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label, value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            SizedBox(
              width: 96,
              child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.cTextPrimary)),
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.cTextPrimary),
              ),
            ),
            const SizedBox(width: 6),
            Icon(CupertinoIcons.chevron_forward, size: 14, color: context.cTextSecondary),
          ]),
        ),
      );
}
