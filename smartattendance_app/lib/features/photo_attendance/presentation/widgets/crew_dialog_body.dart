// ============================================================================
// ARCHIVO: crew_dialog_body.dart
// QUÉ HACE: Renderiza el cuerpo del modal de Cuadrilla (datos del equipo,
//           puestos, zona/vigencia, integrantes y botón de eliminación).
// PARA QUÉ SIRVE: Desacopla la vista del controlador en `crew_dialog.dart`.
// CÓMO FUNCIONA: Compone `IosFormGroup`, `CrewPositionsSection`,
//                `CrewZoneValiditySection` y `CrewMembersList`.
// POR QUÉ: Cumple SRP y mantiene `crew_dialog.dart` < 199 líneas físicas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import '../../../../core/design_system/ios_modal_scaffold.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/local_actor.dart';
import '../../domain/photo_record.dart';
import 'crew_members_list.dart';
import 'crew_positions_section.dart';
import 'crew_zone_validity_section.dart';

/// Cuerpo visual del diálogo de creación y edición de cuadrillas.
class CrewDialogBody extends StatelessWidget {
  const CrewDialogBody({
    super.key,
    required this.crew,
    required this.zones,
    required this.actor,
    required this.workers,
    required this.nameCtrl,
    required this.supervisorCtrl,
    required this.alternateCtrl,
    required this.newZoneNameCtrl,
    required this.newZoneAddressCtrl,
    required this.allPositions,
    required this.customPositions,
    required this.selectedPositions,
    required this.selectedZoneId,
    required this.newZoneSentinel,
    required this.validFrom,
    required this.validUntil,
    required this.busy,
    required this.pendingRolesByWorkerId,
    required this.onSupervisorChanged,
    required this.onPickSupervisor,
    required this.onTogglePosition,
    required this.onCreatePosition,
    required this.onEditPosition,
    required this.onDeletePosition,
    required this.onZoneChanged,
    required this.onPickDate,
    required this.onAddPendingMember,
    required this.onRemovePendingMember,
    required this.onDeleteCrew,
  });

  final Map<String, Object?>? crew;
  final List<Map<String, Object?>> zones;
  final LocalActor actor;
  final List<LocalWorker> workers;
  final TextEditingController nameCtrl, supervisorCtrl, alternateCtrl, newZoneNameCtrl, newZoneAddressCtrl;
  final List<String> allPositions, customPositions;
  final Set<String> selectedPositions;
  final int? selectedZoneId;
  final int newZoneSentinel;
  final String? validFrom, validUntil;
  final bool busy;
  final Map<int, String> pendingRolesByWorkerId;
  final VoidCallback onSupervisorChanged, onPickSupervisor, onDeleteCrew;
  final ValueChanged<String> onTogglePosition;
  final Future<void> Function(String) onCreatePosition, onDeletePosition;
  final Future<void> Function(String, String) onEditPosition;
  final ValueChanged<int?> onZoneChanged;
  final ValueChanged<bool> onPickDate;
  final void Function(LocalWorker, String) onAddPendingMember;
  final ValueChanged<int> onRemovePendingMember;

  @override
  Widget build(BuildContext context) {
    final supWorker = workers.where((w) => w.document.trim() == supervisorCtrl.text.trim()).firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      IosFormGroup(header: 'Datos de la Cuadrilla', children: [
        IosFormFieldRow(label: 'Equipo', placeholder: 'Ej. Cuadrilla Operativa Norte', controller: nameCtrl, textCapitalization: TextCapitalization.words),
        IosFormFieldRow(
          label: supWorker != null ? 'Supervisor (${supWorker.name.split(' ').first})' : 'Supervisor',
          placeholder: 'Cédula del encargado',
          controller: supervisorCtrl,
          keyboardType: TextInputType.number,
          onChanged: (_) => onSupervisorChanged(),
          trailing: actor.isStrictAdmin && workers.isNotEmpty
              ? GestureDetector(
                  onTap: onPickSupervisor,
                  child: const Text('Elegir', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF007AFF))),
                )
              : null,
        ),
        IosFormFieldRow(label: 'Suplente', placeholder: 'Cédula adicional (opcional)', controller: alternateCtrl, keyboardType: TextInputType.number),
      ]),
      const SizedBox(height: 10),
      CrewPositionsSection(
        allPositions: allPositions,
        customPositions: customPositions,
        selectedPositions: selectedPositions,
        isStrictAdmin: actor.isStrictAdmin,
        onTogglePosition: onTogglePosition,
        onCreatePosition: onCreatePosition,
        onEditPosition: onEditPosition,
        onDeletePosition: onDeletePosition,
      ),
      const SizedBox(height: 10),
      CrewZoneValiditySection(
        zones: zones,
        selectedZoneId: selectedZoneId,
        newZoneSentinel: newZoneSentinel,
        newZoneNameController: newZoneNameCtrl,
        newZoneAddressController: newZoneAddressCtrl,
        validFrom: validFrom,
        validUntil: validUntil,
        busy: busy,
        onZoneChanged: onZoneChanged,
        onPickDate: onPickDate,
      ),
      CrewMembersList(
        crewId: crew?['id'] as int?,
        availablePositions: selectedPositions.toList(),
        pendingRolesByWorkerId: pendingRolesByWorkerId,
        onAddPendingMember: onAddPendingMember,
        onRemovePendingMember: onRemovePendingMember,
      ),
      if (crew != null) ...[
        const SizedBox(height: 14),
        CupertinoButton(
          color: AppColors.systemRed.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          padding: const EdgeInsets.symmetric(vertical: 10),
          onPressed: busy ? null : onDeleteCrew,
          child: const Text('Eliminar Cuadrilla', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.systemRed)),
        ),
      ],
    ]);
  }
}
