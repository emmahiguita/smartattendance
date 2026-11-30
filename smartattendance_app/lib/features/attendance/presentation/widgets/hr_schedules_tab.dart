// ============================================================================
// ARCHIVO: hr_schedules_tab.dart
// QUÉ HACE: Pestaña "Horarios" en Gestión RRHH con barra compacta de cobertura
//           del día, plantillas de turno duales y asignación por colaborador.
// PARA QUÉ SIRVE: Maximiza el espacio útil en móvil/escritorio eliminando el
//                 calendario mensual voluminoso y priorizando la operación.
// CÓMO FUNCIONA: Muestra resumen diario + "Asignar en bloque", lista de
//                `HrShiftTemplatesStrip` y filtro de `HrWorkerScheduleTile`.
// POR QUÉ: Aprovecha al 100% la pantalla sin scroll excesivo (< 199 líneas).
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../photo_attendance/domain/photo_record.dart';
import '../../../photo_attendance/domain/shift_template.dart';
import '../../../photo_attendance/presentation/local_providers.dart';
import '../../../photo_attendance/presentation/shift_template_dialog.dart';
import 'bulk_shift_assignment_dialog.dart';
import 'hr_shift_templates_strip.dart';
import 'hr_worker_schedule_tile.dart';

/// Pestaña operativa de gestión de turnos y asignación por colaborador.
class HrSchedulesTab extends ConsumerStatefulWidget {
  const HrSchedulesTab({super.key});
  @override
  ConsumerState<HrSchedulesTab> createState() => _HrSchedulesTabState();
}

class _HrSchedulesTabState extends ConsumerState<HrSchedulesTab> {
  String _searchWorker = '', _workerFilter = 'all';

  void _showShiftDialog({ShiftTemplate? template}) {
    ShiftTemplateDialog.show(context, template: template).then((saved) {
      if (saved == true && mounted) ref.invalidate(shiftTemplatesProvider);
    });
  }

  Future<void> _deleteShift(ShiftTemplate template) async {
    if (template.id == null) return;
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Eliminar Turno'),
        content: Text('¿Deseas eliminar la plantilla "${template.name}"?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(localAdminStoreProvider).deleteShiftTemplate(template.id!);
      ref.invalidate(shiftTemplatesProvider);
    }
  }

  Future<void> _assignShift(LocalWorker worker, ShiftTemplate template) async {
    await ref
        .read(localAdminStoreProvider)
        .assignShiftToWorkers(workerIds: [worker.id], template: template);
    ref.invalidate(localWorkersProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Horario "${template.name}" asignado a ${worker.name}.'),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  Future<void> _removeSchedule(LocalWorker worker) async {
    await ref.read(localAdminStoreProvider).removeScheduleFromWorker(worker.id);
    ref.invalidate(localWorkersProvider);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final workers = ref.watch(localWorkersProvider).valueOrNull ?? const [];
    final templates = ref.watch(shiftTemplatesProvider).valueOrNull ?? const [];
    final scheduledToday = workers
        .where((w) => w.schedule?.weekdays.contains(now.weekday) ?? false)
        .length;
    final todayLabel = DateFormat('EEE d MMM', 'es').format(now).toUpperCase();

    final filtered = workers.where((w) {
      if (_workerFilter == 'with' && w.schedule == null) return false;
      if (_workerFilter == 'without' && w.schedule != null) return false;
      if (_searchWorker.isEmpty) return true;
      final t = _searchWorker.toLowerCase();
      return w.name.toLowerCase().contains(t) || w.document.contains(t);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (workers.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text('HOY $todayLabel · $scheduledToday de ${workers.length} con turno',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.35, color: context.cTextSecondary)),
                GestureDetector(
                  onTap: () => BulkShiftAssignmentDialog.show(context, workers: workers),
                  child: Text('Asignar en bloque', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.cPrimary)),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 0.5, color: context.cBorder),
          const SizedBox(height: 8),
        ],
        HrShiftTemplatesStrip(
          workers: workers,
          templates: templates,
          onCreateShift: () => _showShiftDialog(),
          onEditShift: (t) => _showShiftDialog(template: t),
          onDeleteShift: _deleteShift,
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text('ASIGNACIÓN POR COLABORADOR (${filtered.length})',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: context.cTextSecondary)),
        ),
        CupertinoSlidingSegmentedControl<String>(
          groupValue: _workerFilter,
          backgroundColor: context.isDark
              ? const Color(0xFF0E1B2E)
              : const Color(0xFFEAF0F8),
          thumbColor:
              context.isDark ? const Color(0xFF1D3557) : Colors.white,
          children: {
            'all': _segText('Todos', _workerFilter == 'all'),
            'with': _segText('Con horario', _workerFilter == 'with'),
            'without': _segText('Sin horario', _workerFilter == 'without'),
          },
          onValueChanged: (v) => setState(() => _workerFilter = v ?? 'all'),
        ),
        const SizedBox(height: 8),
        CupertinoSearchTextField(
          placeholder: 'Buscar colaborador por nombre o cédula…',
          style: TextStyle(fontSize: 13, color: context.cTextPrimary),
          onChanged: (v) => setState(() => _searchWorker = v),
        ),
        const SizedBox(height: 8),
        Divider(height: 1, thickness: 0.5, color: context.cBorder),
        Column(
          children: [
            for (var i = 0; i < filtered.length; i++) ...[
              HrWorkerScheduleTile(
                worker: filtered[i],
                templates: templates,
                activeWeekday: now.weekday,
                onAssignShift: (t) => _assignShift(filtered[i], t),
                onRemoveSchedule: () => _removeSchedule(filtered[i]),
              ),
              Divider(
                height: 1,
                thickness: 0.5,
                indent: i < filtered.length - 1 ? 32 : 0,
                color: context.cBorder,
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _segText(String text, bool sel) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
            color: context.cTextPrimary,
          ),
        ),
      );
}
