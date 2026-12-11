// ============================================================================
// ARCHIVO: worker_dialog_pickers.dart
// QUÉ HACE: Selectores flotantes iOS para el diálogo de afiliación de
//           colaboradores (puesto, horario, tolerancia y equipo/sitio).
// PARA QUÉ SIRVE: Desacopla los menús modales de `worker_dialog_actions.dart`.
// CÓMO FUNCIONA: Invoca `showIosGlassFloatingMenu` y `showCupertinoDialog`.
// POR QUÉ: Cumple SRP y mantiene `worker_dialog_actions.dart` < 199 líneas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import '../../../../core/design_system/ios_floating_glass_sheet.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/roles.dart';
import '../domain/shift_template.dart';

/// Abre menú de puesto/rol y retorna el seleccionado o `'__create_new__'`.
Future<String?> pickWorkerDialogRole(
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
    title: 'Puesto y Nivel de Acceso',
    subtitle: 'Selecciona Operador, Colaborador, Operario u otro puesto',
    actions: [
      for (final pos in positions)
        IosGlassAction<String>(
          label: pos,
          subtitle: AppRoles.descriptionFor(pos),
          value: pos,
          icon: AppRoles.isStrictAdmin(pos)
              ? CupertinoIcons.shield_fill
              : (AppRoles.isSupervisorOrManager(pos)
                  ? CupertinoIcons.person_2_fill
                  : CupertinoIcons.person_fill),
        ),
      if (isStrictAdmin)
        const IosGlassAction<String>(
          label: '+ Crear nuevo puesto laboral…',
          subtitle: 'Exclusivo del Administrador (queda guardado en el sistema)',
          value: '__create_new__',
          icon: CupertinoIcons.add_circled_solid,
        ),
    ],
  );
}

/// Abre diálogo Cupertino para crear un nuevo puesto laboral personalizado.
Future<String?> promptNewJobPosition(BuildContext context) async {
  final ctrl = TextEditingController();
  final created = await showCupertinoDialog<String>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: const Text('Crear Nuevo Puesto'),
      content: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: CupertinoTextField(
          controller: ctrl,
          placeholder: 'Ej. Operador de Red, Fontanero…',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: ctx.cTextPrimary,
          ),
          placeholderStyle: TextStyle(
            fontSize: 13.5,
            color: ctx.cTextSecondary.withValues(alpha: 0.78),
          ),
          textCapitalization: TextCapitalization.words,
          autofocus: true,
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancelar'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
          child: const Text('Crear'),
        ),
      ],
    ),
  );
  ctrl.dispose();
  return created;
}

/// Selector flotante de plantilla de horario.
Future<ShiftTemplate?> pickWorkerDialogSchedule(
  BuildContext context,
  List<ShiftTemplate> templates,
) =>
    showIosGlassFloatingMenu<ShiftTemplate>(
      context: context,
      title: 'Horario y Turno Asignado',
      subtitle: 'Selecciona la jornada laboral predefinida',
      actions: [
        for (final t in templates)
          IosGlassAction<ShiftTemplate>(
            label: t.name,
            subtitle: t.timeFormattedDual,
            value: t,
            icon: CupertinoIcons.clock_fill,
          ),
      ],
    );

/// Selector flotante de tolerancia horaria.
Future<String?> pickWorkerDialogTolerance(BuildContext context) {
  const opts = [
    'Turno exacto',
    'Tolerancia ±30 min',
    'Tolerancia ±60 min',
    'Sin límite de hora',
  ];
  return showIosGlassFloatingMenu<String>(
    context: context,
    title: 'Rango de Marcación Permitido',
    subtitle: 'Ventana de flexibilidad horaria autorizada',
    actions: [
      for (final opt in opts)
        IosGlassAction<String>(
          label: opt,
          value: opt,
          icon: CupertinoIcons.timer_fill,
        ),
    ],
  );
}

/// Selector flotante de cuadrilla/equipo con opción de creación.
Future<Map<String, Object?>?> pickWorkerDialogCrew(
  BuildContext context,
  List<Map<String, Object?>> teams,
) =>
    showIosGlassFloatingMenu<Map<String, Object?>>(
      context: context,
      title: 'Asignar a Equipo y Sitio',
      subtitle: 'Selecciona la cuadrilla o crea una nueva con dirección',
      actions: [
        for (final tm in teams)
          IosGlassAction<Map<String, Object?>>(
            label: tm['name'] as String,
            subtitle: tm['zone_name'] != null
                ? 'Sitio: ${tm['zone_name']} (${tm['zone_address'] ?? 'Sin dirección'})'
                : 'Sin sitio fijo asignado',
            value: tm,
            icon: CupertinoIcons.person_2_fill,
          ),
        const IosGlassAction<Map<String, Object?>>(
          label: '+ Crear Nuevo Equipo con Puestos y Sitio…',
          subtitle: 'Abre el configurador de Nuevo Equipo',
          value: {'id': -1},
          icon: CupertinoIcons.add_circled_solid,
        ),
      ],
    );
