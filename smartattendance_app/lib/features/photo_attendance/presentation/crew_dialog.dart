// ============================================================================
// ARCHIVO: crew_dialog.dart
// QUÉ HACE: Modal estilo iOS Inset Grouped para crear o editar un Equipo
//           ("Nuevo Equipo" / "Detalle de Cuadrilla") con supervisor, puestos,
//           sitio con dirección e integrantes.
// PARA QUÉ SIRVE: Administra cuadrillas operativas y sus puestos asignables.
// CÓMO FUNCIONA: Coordina estado, validaciones y persistencia delegando el
//                cuerpo visual a `CrewDialogBody` y guardado a `persistCrewDialog`.
// POR QUÉ: Aplica SRP y cumple límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/design_system/ios_modal_scaffold.dart';
import '../../../../core/utils/roles.dart';
import '../domain/photo_record.dart';
import 'local_providers.dart';
import 'widgets/crew_dialog_body.dart';
import 'widgets/crew_dialog_persistence.dart';

/// Diálogo modal de creación y edición de cuadrillas.
class CrewDialog extends ConsumerStatefulWidget {
  const CrewDialog({super.key, this.crew, required this.zones});
  final Map<String, Object?>? crew;
  final List<Map<String, Object?>> zones;

  @override
  ConsumerState<CrewDialog> createState() => _CrewDialogState();
}

class _CrewDialogState extends ConsumerState<CrewDialog> {
  static const int _newZoneSentinel = -1;
  final _name = TextEditingController(), _supervisor = TextEditingController();
  final _alternate = TextEditingController(), _newZoneName = TextEditingController();
  final _newZoneAddress = TextEditingController();
  String? _from, _until, _error;
  int? _zone;
  bool _busy = false;
  List<String> _customPositions = const [];
  List<String> _allPositions = List.of(AppRoles.operationalPositions);
  Set<String> _selectedPositions = {'Operador', 'Colaborador', 'Operario', 'Promotor'};
  final Map<int, String> _pendingRolesByWorkerId = {};

  @override
  void initState() {
    super.initState();
    final team = widget.crew;
    _from = DateTime.now().toIso8601String().split('T').first;
    _until = DateTime.now().add(const Duration(days: 365)).toIso8601String().split('T').first;
    if (team != null) {
      _name.text = team['name'] as String;
      _supervisor.text = team['supervisor_document'] as String;
      _alternate.text = team['driver_document'] as String? ?? '';
      _zone = team['zone_id'] as int?;
      _from = team['valid_from'] as String;
      _until = team['valid_until'] as String;
    } else {
      final actor = ref.read(localActorProvider);
      if (actor.document.trim().isNotEmpty) _supervisor.text = actor.document.trim();
      if (widget.zones.isNotEmpty) _zone = widget.zones.first['id'] as int?;
    }
    _loadPositions();
  }

  Future<void> _loadPositions() async {
    final store = ref.read(localAdminStoreProvider);
    final custom = await store.customJobPositions();
    final crewPos = await store.crewPositions(widget.crew?['id'] as int?);
    if (!mounted) return;
    setState(() {
      _customPositions = custom;
      _allPositions = AppRoles.mergePositions(custom, includeManagement: false);
      _selectedPositions = crewPos.toSet();
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _supervisor, _alternate, _newZoneName, _newZoneAddress]) { c.dispose(); }
    super.dispose();
  }
  Future<void> _pickSupervisor(List<LocalWorker> workers) async {
    final chosen = await pickCrewSupervisorSheet(context, workers);
    if (chosen != null && mounted) setState(() => _supervisor.text = chosen.document);
  }

  Future<void> _updatePositionCatalog(Future<List<String>> Function() op, String errMsg, void Function() onSuccess) async {
    try {
      final updated = await op();
      if (!mounted) return;
      setState(() { _error = null; _customPositions = updated; _allPositions = AppRoles.mergePositions(updated, includeManagement: false); onSuccess(); });
    } catch (e) { if (mounted) setState(() => _error = e is FormatException ? e.message : errMsg); }
  }

  Future<void> _createPosition(String name) => _updatePositionCatalog(
        () => ref.read(localAdminStoreProvider).addCustomJobPosition(name),
        'No se pudo crear el puesto.', () => _selectedPositions.add(name.trim()),
      );

  Future<void> _editPosition(String oldName, String newName) async {
    await _updatePositionCatalog(
      () => ref.read(localAdminStoreProvider).renameCustomJobPosition(oldName, newName),
      'No se pudo corregir el puesto.', () {
        if (_selectedPositions.remove(oldName)) _selectedPositions.add(newName.trim());
        _pendingRolesByWorkerId.updateAll((_, r) => r == oldName ? newName.trim() : r);
      },
    );
    ref.invalidate(localWorkersProvider);
  }

  Future<void> _deletePosition(String position) => _updatePositionCatalog(
        () => ref.read(localAdminStoreProvider).deleteCustomJobPosition(position),
        'No se pudo quitar el puesto.', () {
          _selectedPositions.remove(position);
          if (_selectedPositions.isEmpty && _allPositions.isNotEmpty) _selectedPositions.add(_allPositions.first);
          final fallback = _selectedPositions.first;
          _pendingRolesByWorkerId.updateAll((_, r) => r == position ? fallback : r);
        },
      );

  Future<void> _pickDate(bool start) async {
    final date = await showDatePicker(
      context: context, initialDate: DateTime.tryParse((start ? _from : _until) ?? '') ?? DateTime.now(),
      firstDate: DateTime(2020), lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    setState(() => start ? _from = date.toIso8601String().split('T').first : _until = date.toIso8601String().split('T').first);
  }

  Future<void> _save() async {
    final actor = ref.read(localActorProvider);
    if (!actor.isStrictAdmin && actor.document.trim().isNotEmpty) _supervisor.text = actor.document.trim();
    if (_name.text.trim().isEmpty || _supervisor.text.trim().isEmpty) {
      return setState(() => _error = 'Completa el nombre del equipo y cédula del supervisor.');
    }
    if (_selectedPositions.isEmpty) {
      return setState(() => _error = 'Selecciona al menos un puesto laboral (Operador, Colaborador, Operario, etc.).');
    }
    setState(() => (_busy = true, _error = null));
    try {
      await persistCrewDialog(
        store: ref.read(localAdminStoreProvider), existingCrewId: widget.crew?['id'] as int?,
        name: _name.text.trim(), supervisorDocument: _supervisor.text.trim(),
        alternateDocument: _alternate.text.trim(), selectedZoneId: _zone,
        newZoneSentinel: _newZoneSentinel, newZoneName: _newZoneName.text.trim(),
        newZoneAddress: _newZoneAddress.text.trim(), validFrom: _from, validUntil: _until,
        selectedPositions: _selectedPositions.toList(), pendingRolesByWorkerId: _pendingRolesByWorkerId,
      );
      ref.invalidate(localWorkersProvider);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = error is FormatException ? error.message : 'No se pudo guardar el equipo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final id = widget.crew?['id'] as int?;
    if (id == null) return;
    setState(() => (_busy = true, _error = null));
    try {
      await ref.read(localAdminStoreProvider).deleteCrew(id);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = e is FormatException ? e.message : 'No se pudo eliminar el equipo.');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final actor = ref.watch(localActorProvider);
    final workers = ref.watch(localWorkersProvider).valueOrNull ?? const [];
    return PopScope(
      canPop: !_busy,
      child: IosFloatingModal(
        title: widget.crew == null ? 'Nuevo Equipo' : 'Detalle de Cuadrilla',
        isSaving: _busy, errorMessage: _error, onSave: _save,
        child: CrewDialogBody(
          crew: widget.crew, zones: widget.zones, actor: actor, workers: workers,
          nameCtrl: _name, supervisorCtrl: _supervisor, alternateCtrl: _alternate,
          newZoneNameCtrl: _newZoneName, newZoneAddressCtrl: _newZoneAddress,
          allPositions: _allPositions, customPositions: _customPositions, selectedPositions: _selectedPositions,
          selectedZoneId: _zone, newZoneSentinel: _newZoneSentinel, validFrom: _from, validUntil: _until,
          busy: _busy, pendingRolesByWorkerId: _pendingRolesByWorkerId,
          onSupervisorChanged: () => setState(() {}), onPickSupervisor: () => _pickSupervisor(workers),
          onTogglePosition: (pos) => setState(() {
            (_selectedPositions.contains(pos) && _selectedPositions.length > 1) ? _selectedPositions.remove(pos) : _selectedPositions.add(pos);
          }),
          onCreatePosition: _createPosition, onEditPosition: _editPosition, onDeletePosition: _deletePosition,
          onZoneChanged: (v) => setState(() => _zone = v), onPickDate: _pickDate,
          onAddPendingMember: (w, role) => setState(() => _pendingRolesByWorkerId[w.id] = role),
          onRemovePendingMember: (id) => setState(() => _pendingRolesByWorkerId.remove(id)), onDeleteCrew: _delete,
        ),
      ),
    );
  }
}
