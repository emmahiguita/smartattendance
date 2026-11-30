// ============================================================================
// ARCHIVO: admin_dashboard_area_view.dart
// QUÉ HACE: Renderiza la vista de asistencias agrupadas por área del panel
//           Super Usuario junto con la fila adaptativa de tarjetas KPI.
// PARA QUÉ SIRVE: Mantiene cada vista del panel administrativo bajo 199 líneas
//                 físicas aplicando SRP y despeje seguro sobre el dock.
// CÓMO FUNCIONA: Usa `LayoutBuilder` para evitar distorsión de ancho en KPIs y
//                `HomeNavigationBar.dockClearance` para proteger la última fila.
// POR QUÉ: Evita archivos monolíticos y garantiza cero solapamientos.
// ============================================================================

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/premium_animations.dart';
import '../../data/models/attendance_model.dart';
import '../widgets/home_navigation_bar.dart';
import '../widgets/premium_area_sections.dart';
import '../widgets/premium_kpi_card.dart';
import 'admin_dashboard_export.dart';

/// Vista de asistencias agrupadas por área con despeje inferior seguro.
class AdminAttendancesAreaView extends StatelessWidget {
  const AdminAttendancesAreaView({
    super.key,
    required this.isLoading,
    required this.records,
    required this.selectedArea,
    required this.onAreaSelected,
  });

  final bool isLoading;
  final List<AttendanceModel> records;
  final String? selectedArea;
  final ValueChanged<String?> onAreaSelected;

  @override
  Widget build(BuildContext context) {
    final bottomPad = HomeNavigationBar.dockClearance(context);
    if (isLoading) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 24, 24, bottomPad),
        child: const Column(children: [
          TableRowSkeleton(),
          SizedBox(height: 12),
          TableRowSkeleton(),
        ]),
      );
    }
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Registro de Asistencias',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: context.cTextPrimary)),
          const SizedBox(height: 4),
          Text('Organizado por áreas (cargo del empleado)',
              style: TextStyle(fontSize: 13, color: context.cTextSecondary)),
          const SizedBox(height: 20),
          AreaGroupedAttendanceList(
            attendances: records,
            selectedArea: selectedArea,
            onAreaSelected: onAreaSelected,
          ),
        ],
      ),
    );
  }
}

/// Fila adaptativa de KPIs que evita distorsión en escritorio y móvil.
class AdminKpiRow extends StatelessWidget {
  const AdminKpiRow({super.key, required this.kpis, required this.wide});
  final List<KpiData> kpis;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    if (wide) {
      return Row(
        children: [
          for (var i = 0; i < kpis.length; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i < kpis.length - 1 ? 16 : 0),
                child: EnterpriseKpiCard(
                  title: kpis[i].title,
                  value: kpis[i].value,
                  icon: kpis[i].icon,
                  trendColor: kpis[i].color,
                ),
              ),
            ),
        ],
      );
    }
    return LayoutBuilder(
      builder: (_, c) {
        final cardW = ((c.maxWidth - 12) / 2).clamp(130.0, 400.0);
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: kpis
              .map((k) => SizedBox(
                    width: cardW,
                    child: EnterpriseKpiCard(
                      title: k.title,
                      value: k.value,
                      icon: k.icon,
                      trendColor: k.color,
                    ),
                  ))
              .toList(),
        );
      },
    );
  }
}
