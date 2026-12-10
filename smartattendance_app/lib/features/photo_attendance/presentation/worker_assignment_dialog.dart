// ============================================================================
// ARCHIVO: worker_assignment_dialog.dart
// QUÉ HACE: Modal flotante Apple iOS para asignar Puesto, Equipo, Sitio con
//           Dirección Real, Horario y Horas Extras a un colaborador.
// PARA QUÉ SIRVE: Administra la asignación operativa completa desde la ficha.
// CÓMO FUNCIONA: Carga configuración desde `LocalAdminStore`, geocodifica el
//                sitio si cambia y delega selectores a `worker_assignment_pickers.dart`.
// POR QUÉ: Aplica SRP y cumple límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/design_system/ios_modal_scaffold.dart';
import '../../../../core/theme/app_colors.dart';
import '../domain/photo_record.dart';
import '../domain/shift_template.dart';
import '../domain/work_schedule.dart';
import 'crew_dialog.dart';
import 'local_providers.dart';
import 'worker_assignment_pickers.dart';
import 'worker_assignment_saver.dart';

/// Modal de asignación de puesto, equipo, sede, horario y horas extras.
class WorkerAssignmentDialog extends ConsumerStatefulWidget {
  const WorkerAssignmentDialog({super.key, required this.worker});
  final LocalWorker worker;

  @override
  ConsumerState<WorkerAssignmentDialog> createState() => _WorkerAssignmentDialogState();
}

class _WorkerAssignmentDialogState extends ConsumerState<WorkerAssignmentDialog> {
  final _reference = TextEditingController();
  final _siteName = TextEditingController();
  final _siteAddress = TextEditingController();
  List<Map<String, Object?>> _teams = [], _zones = [];
  List<ShiftTemplate> _templates = [];
  List<String> _customPositions = [];
  int? _team;
  WorkSchedule? _schedule;
  int _overtimeMinutes = 0;
  late String _role = widget.worker.job.isNotEmpty ? widget.worker.job : 'Operador';
  bool _loading = true, _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final store = ref.read(localAdminStoreProvider);
      await store.ensureDefaultData();
      final teams = await store.crewsWithZones();
      final zones = await store.rows('work_zones');
      final templates = await store.shiftTemplates();
      final customPos = await store.customJobPositions();
      final worker = await store.workerConfig(widget.worker.id);
      if (!mounted) return;
      _schedule = WorkSchedule.decode(worker['schedule_json'] as String?);
      _overtimeMinutes = _schedule?.assignedOvertimeMinutes ?? 0;
      _team = worker['crew_id'] as int?;
      _role = (worker['job'] as String?)?.trim().isNotEmpty == true ? worker['job'] as String : 'Operador';
      _reference.text = worker['authorization_reference'] as String? ?? 'Autorización firmada en expediente RRHH';
      _teams = teams;
      _zones = zones;
      _templates = templates;
      _customPositions = customPos;
      _syncSiteFieldsFromTeam(_team);
    } catch (_) {
      if (mounted) _error = 'No se pudo cargar la configuración.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _syncSiteFieldsFromTeam(int? teamId) {
    final sel = _teams.where((t) => t['id'] == teamId).firstOrNull;
    if (sel != null) {
      _siteName.text = (sel['zone_name'] as String?) ?? '';
      _siteAddress.text = (sel['zone_address'] as String?) ?? '';
    }
  }

  Future<void> _save() async {
    setState(() => (_busy = true, _error = null));
    try {
      await saveWorkerAssignment(
        store: ref.read(localAdminStoreProvider),
        workerId: widget.worker.id,
        teamId: _team,
        teams: _teams,
        siteName: _siteName.text,
        siteAddress: _siteAddress.text,
        schedule: _schedule,
        overtimeMinutes: _overtimeMinutes,
        reference: _reference.text,
        role: _role,
      );
      ref.invalidate(localWorkersProvider);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = error is FormatException ? error.message : 'No se pudo guardar.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteUser() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Eliminar / Dar de Baja'),
        content: Text('¿Deseas eliminar a "${widget.worker.name}" ($_role)? Ya no podrá iniciar sesión con su cédula.'),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          CupertinoDialogAction(isDestructiveAction: true, onPressed: () => Navigator.pop(ctx, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => (_busy = true, _error = null));
    try {
      await ref.read(localAdminStoreProvider).deleteWorker(widget.worker.id);
      ref.invalidate(localWorkersProvider);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => (_error = e is FormatException ? e.message : 'No se pudo eliminar.', _busy = false));
    }
  }

  Future<void> _handlePickTeam() async {
    final selected = await pickWorkerTeamSheet(context, teams: _teams);
    if (!mounted) return;
    if (selected == -1) {
      final created = await showDialog<bool>(context: context, barrierDismissible: false, builder: (_) => CrewDialog(zones: _zones));
      if (created == true && mounted) await _load();
      return;
    }
    if (selected != _team) setState(() { _team = selected; _syncSiteFieldsFromTeam(selected); });
  }

  @override
  void dispose() { _reference.dispose(); _siteName.dispose(); _siteAddress.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final sel = _teams.where((t) => t['id'] == _team).firstOrNull;
    final teamName = sel != null ? (sel['zone_name'] != null ? '${sel['name']} (${sel['zone_name']})' : sel['name'] as String) : 'Sin equipo asignado';
    final scheduleLabel = _schedule != null ? (_schedule!.shiftName ?? _schedule!.timeWindowFormatted) : 'Sin horario fijo';
    final overtimeLabel = _overtimeMinutes > 0 ? '+${_overtimeMinutes ~/ 60}h Extras Asignadas' : 'Sin horas extras';

    return IosFloatingModal(
      title: widget.worker.name, saveLabel: 'Guardar', isSaving: _busy || _loading,
      errorMessage: _error, onSave: _save,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        IosFormGroup(header: 'PUESTO, EQUIPO, SITIO CON DIRECCIÓN Y HORARIO', children: [
          WorkerAssignmentRowPicker(label: 'Puesto / Rol', value: _role, onTap: () async {
            final res = await pickWorkerRoleSheet(context, isStrictAdmin: ref.read(localActorProvider).isStrictAdmin, customPositions: _customPositions);
            if (mounted && res != null) setState(() => _role = res);
          }),
          WorkerAssignmentRowPicker(label: 'Equipo', value: teamName, onTap: _handlePickTeam),
          if (_team != null) ...[
            IosFormFieldRow(label: 'Sitio trabajo', placeholder: 'Ej. Planta Acueducto', controller: _siteName, textCapitalization: TextCapitalization.words),
            IosFormFieldRow(label: 'Dirección', placeholder: 'Ej. Calle 25 # 20-30, Dosquebradas', controller: _siteAddress, textCapitalization: TextCapitalization.sentences),
          ],
          WorkerAssignmentRowPicker(label: 'Horario', value: scheduleLabel, onTap: () async {
            final res = await pickWorkerScheduleSheet(context, templates: _templates, overtimeMinutes: _overtimeMinutes);
            if (mounted) setState(() => _schedule = res);
          }),
          WorkerAssignmentRowPicker(label: 'Horas Extras', value: overtimeLabel, onTap: () async {
            final res = await pickWorkerOvertimeSheet(context);
            if (mounted && res != null) setState(() => _overtimeMinutes = res);
          }),
          IosFormFieldRow(label: 'Soporte', placeholder: 'Referencia RRHH', controller: _reference),
        ]),
        const SizedBox(height: 12),
        if (widget.worker.document.trim() != ref.watch(localActorProvider).document.trim())
          CupertinoButton(
            color: AppColors.systemRed.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            padding: const EdgeInsets.symmetric(vertical: 10),
            onPressed: _busy ? null : _deleteUser,
            child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(CupertinoIcons.trash, size: 15, color: AppColors.systemRed),
              SizedBox(width: 6),
              Text('Eliminar Usuario / Dar de Baja', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.systemRed)),
            ]),
          ),
      ]),
    );
  }
}
