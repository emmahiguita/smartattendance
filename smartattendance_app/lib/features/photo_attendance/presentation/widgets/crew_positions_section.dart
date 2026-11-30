// ============================================================================
// ARCHIVO: crew_positions_section.dart
// QUÉ HACE: Sección interactiva para seleccionar los puestos laborales aplicados
//           a un equipo y permitir al Administrador crear, corregir (renombrar)
//           y quitar (eliminar) puestos personalizados en SQLite.
// CÓMO FUNCIONA: Renderiza chips `CrewPositionChip`; los puestos creados por el
//                Administrador muestran acciones directas para editar o quitar.
// POR QUÉ: Permite corregir errores al agregar puestos sin salir de Nuevo Equipo
//          y mantiene el archivo compacto (< 130 líneas).
// ============================================================================

import 'package:flutter/cupertino.dart';
import '../../../../core/design_system/aqua_gloss_button.dart';
import '../../../../core/design_system/ios_modal_scaffold.dart';
import '../../../../core/theme/app_theme.dart';
import 'crew_position_chip.dart';

class CrewPositionsSection extends StatelessWidget {
  const CrewPositionsSection({
    super.key,
    required this.allPositions,
    required this.customPositions,
    required this.selectedPositions,
    required this.isStrictAdmin,
    required this.onTogglePosition,
    required this.onCreatePosition,
    required this.onEditPosition,
    required this.onDeletePosition,
  });

  final List<String> allPositions;
  final List<String> customPositions;
  final Set<String> selectedPositions;
  final bool isStrictAdmin;
  final ValueChanged<String> onTogglePosition;
  final ValueChanged<String> onCreatePosition;
  final void Function(String oldName, String newName) onEditPosition;
  final ValueChanged<String> onDeletePosition;

  Future<void> _handleCreate(BuildContext context) async {
    final created = await promptCreatePositionDialog(context);
    if (created != null) onCreatePosition(created);
  }

  Future<void> _handleEdit(BuildContext context, String currentName) async {
    final renamed = await promptEditPositionDialog(context, currentName);
    if (renamed != null) onEditPosition(currentName, renamed);
  }

  Future<void> _handleDelete(BuildContext context, String name) async {
    if (await confirmDeletePositionDialog(context, name)) {
      onDeletePosition(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final customSet = customPositions.map((e) => e.trim().toLowerCase()).toSet();

    return IosFormGroup(
      header: 'Puestos Aplicados al Equipo',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      isStrictAdmin
                          ? 'Selecciona los puestos del equipo o crea uno nuevo:'
                          : 'Selecciona los puestos asignables en este equipo:',
                      style: TextStyle(fontSize: 11.5, color: context.cTextSecondary),
                    ),
                  ),
                  if (isStrictAdmin) ...[
                    const SizedBox(width: 8),
                    AquaGlossButton(
                      icon: CupertinoIcons.plus,
                      label: 'Crear puesto',
                      compact: true,
                      topColor: const Color(0xFF1E4E79),
                      bottomColor: const Color(0xFF0A2540),
                      onPressed: () => _handleCreate(context),
                    ),
                  ],
                ],
              ),
              if (isStrictAdmin && customSet.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Usa el lápiz para corregir o × para quitar los puestos que agregaste.',
                  style: TextStyle(fontSize: 11, color: context.cTextSecondary),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final pos in allPositions)
                    CrewPositionChip(
                      label: pos,
                      selected: selectedPositions.contains(pos),
                      isDark: isDark,
                      canManage: isStrictAdmin && customSet.contains(pos.trim().toLowerCase()),
                      onTap: () => onTogglePosition(pos),
                      onEdit: () => _handleEdit(context, pos),
                      onDelete: () => _handleDelete(context, pos),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
