// ============================================================================
// ARCHIVO: premium_area_sections.dart
// QUÉ HACE: Agrupa asistencias por cargo/área con chips de filtro horizontal
//           y renderiza las secciones mediante `AreaSectionCard`.
// PARA QUÉ SIRVE: Vista por áreas en el panel administrativo.
// CÓMO FUNCIONA: Extrae áreas únicas ordenadas, filtra según selección y
//                delega cada bloque a `AreaSectionCard`.
// POR QUÉ: Aplica SRP y cumple límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/attendance_model.dart';
import 'premium_area_section_card.dart';

/// Registros de asistencia organizados y filtrables por área/cargo.
class AreaGroupedAttendanceList extends StatelessWidget {
  final List<AttendanceModel> attendances;
  final String? selectedArea;
  final void Function(String?) onAreaSelected;

  const AreaGroupedAttendanceList({
    super.key,
    required this.attendances,
    required this.selectedArea,
    required this.onAreaSelected,
  });

  @override
  Widget build(BuildContext context) {
    final areas = <String>{
      for (final a in attendances) a.cargoEmpleado ?? 'Sin área',
    }.toList()
      ..sort();

    final visible = selectedArea == null
        ? attendances
        : attendances.where((a) => (a.cargoEmpleado ?? 'Sin área') == selectedArea).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AreaFilterChips(areas: areas, selected: selectedArea, onSelected: onAreaSelected),
        const SizedBox(height: 16),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: Text(
                'No hay registros en esta área',
                style: TextStyle(color: context.cTextSecondary, fontSize: 14),
              ),
            ),
          )
        else
          ..._groupByArea(visible).entries.map(
                (entry) => AreaSectionCard(area: entry.key, records: entry.value),
              ),
      ],
    );
  }

  Map<String, List<AttendanceModel>> _groupByArea(List<AttendanceModel> records) {
    final map = <String, List<AttendanceModel>>{};
    for (final r in records) {
      map.putIfAbsent(r.cargoEmpleado ?? 'Sin área', () => []).add(r);
    }
    return map;
  }
}

class _AreaFilterChips extends StatelessWidget {
  const _AreaFilterChips({
    required this.areas,
    required this.selected,
    required this.onSelected,
  });

  final List<String> areas;
  final String? selected;
  final void Function(String?) onSelected;

  Widget _buildChip(BuildContext context, String label, bool isSelected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.primary,
        backgroundColor: context.cSurface,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : context.cTextPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(color: context.cBorder),
        showCheckmark: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildChip(context, 'Todas', selected == null, () => onSelected(null)),
          for (final area in areas)
            _buildChip(context, area, selected == area, () => onSelected(area)),
        ],
      ),
    );
  }
}
