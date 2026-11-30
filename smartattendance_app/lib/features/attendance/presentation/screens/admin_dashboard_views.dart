// ============================================================================
// ARCHIVO: admin_dashboard_views.dart
// QUÉ HACE: Renderiza la vista principal del tablero Super Usuario (KPIs,
//           tabla de asistencias, exportación y panel lateral semanal).
// PARA QUÉ SIRVE: Desacopla el layout responsivo del estado en
//                 `admin_dashboard_screen.dart` cumpliendo SRP (< 199 líneas).
// CÓMO FUNCIONA: Adapta 70/30 en escritorio y columna fluida en móvil/tablet
//                sin alturas rígidas distorsionadas y con despeje inferior.
// POR QUÉ: Elimina `SizedBox(height: 400)` rígido y protege filas bajo el dock.
// ============================================================================

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/error_widget.dart';
import '../../../../shared/widgets/premium_animations.dart';
import '../../data/models/attendance_model.dart';
import '../viewmodels/admin_dashboard_viewmodel.dart';
import '../widgets/enterprise_side_panel.dart';
import '../widgets/home_navigation_bar.dart';
import '../widgets/premium_attendance_table.dart';
import 'admin_dashboard_area_view.dart';
import 'admin_dashboard_export.dart';

export 'admin_dashboard_area_view.dart';

/// Vista principal del Dashboard administrativo con KPIs, tabla y panel lateral.
class AdminDashboardOverview extends StatelessWidget {
  const AdminDashboardOverview({
    super.key,
    required this.state,
    required this.records,
    required this.isDesktop,
    required this.isTablet,
    required this.exportFrom,
    required this.exportTo,
    required this.onFromChanged,
    required this.onToChanged,
    required this.onExportExcel,
    required this.onRegisterUser,
    required this.onGenerateQr,
    required this.onRefresh,
  });

  final AdminDashboardState state;
  final List<AttendanceModel> records;
  final bool isDesktop;
  final bool isTablet;
  final DateTime? exportFrom;
  final DateTime? exportTo;
  final ValueChanged<DateTime?> onFromChanged;
  final ValueChanged<DateTime?> onToChanged;
  final VoidCallback onExportExcel;
  final VoidCallback onRegisterUser;
  final VoidCallback onGenerateQr;
  final VoidCallback onRefresh;

  List<KpiData> _buildKpis() => [
        KpiData('Empleados', state.totalEmpleados, Icons.group, AppColors.primary),
        KpiData('Entradas Hoy', state.totalEntradasHoy, Icons.how_to_reg,
            AppColors.systemGreen),
        KpiData('Salidas Hoy', state.totalSalidasHoy, Icons.logout,
            AppColors.systemRed),
        KpiData('Ausentes Hoy', state.totalAusentesHoy, Icons.person_remove,
            AppColors.systemOrange),
      ];

  @override
  Widget build(BuildContext context) {
    final bottomPad = HomeNavigationBar.dockClearance(context);
    if (state.isLoading) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 24, 24, bottomPad),
        child: const Column(children: [
          CardSkeleton(),
          SizedBox(height: 24),
          TableRowSkeleton(),
          TableRowSkeleton(),
          TableRowSkeleton(),
        ]),
      );
    }

    if (state.error != null) {
      return EmptyStateWidget(
        title: 'Error al cargar datos',
        message: state.error!,
        icon: Icons.error,
        actionLabel: 'Reintentar',
        onActionPressed: onRefresh,
      );
    }

    final kpis = _buildKpis();
    if (isDesktop) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 24, 24, bottomPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AdminKpiRow(kpis: kpis, wide: true),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 7,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PremiumAttendanceTable(attendances: records),
                      const SizedBox(height: 24),
                      AdminExportSection(
                        exportFrom: exportFrom,
                        exportTo: exportTo,
                        onFromChanged: onFromChanged,
                        onToChanged: onToChanged,
                        onExportExcel: onExportExcel,
                        onRegisterUser: onRegisterUser,
                        onGenerateQr: onGenerateQr,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 3,
                  child: EnterpriseSidePanel(
                    weeklyData: state.weeklyAttendanceChart,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final sidePad = isTablet ? 20.0 : 12.0;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(sidePad, sidePad, sidePad, bottomPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminKpiRow(kpis: kpis, wide: isTablet),
          const SizedBox(height: 16),
          PremiumAttendanceTable(attendances: records),
          const SizedBox(height: 16),
          EnterpriseSidePanel(weeklyData: state.weeklyAttendanceChart),
        ],
      ),
    );
  }
}
