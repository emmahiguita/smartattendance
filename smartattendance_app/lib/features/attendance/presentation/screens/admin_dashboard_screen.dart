// ============================================================================
// ARCHIVO: admin_dashboard_screen.dart
// QUÉ HACE: Pantalla raíz del panel Super Usuario que coordina navegación,
//           búsqueda global, filtros por área y exportación a Excel.
// PARA QUÉ SIRVE: Orquestador limpio del tablero ejecutivo multiplataforma.
// CÓMO FUNCIONA: Adapta sidebar fijo en escritorio y Drawer temático en móvil,
//                delegando la presentación a `admin_dashboard_views.dart`.
// POR QUÉ: Cumple SRP (< 199 líneas), libera `TextEditingController` en dispose
//          y garantiza despeje inferior sin filas tapadas.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/session_controller.dart';
import '../../../../core/design_system/ios_floating_glass_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/confirm_logout.dart';
import '../../../photo_attendance/presentation/worker_dialog.dart';
import '../../../qr/presentation/widgets/generate_qr_dialog.dart';
import '../../data/models/attendance_model.dart';
import '../viewmodels/admin_dashboard_viewmodel.dart';
import '../viewmodels/export_preview_viewmodel.dart';
import '../widgets/export_preview_sheet.dart';
import 'admin_dashboard_header.dart';
import 'admin_dashboard_sidebar.dart';
import 'admin_dashboard_views.dart';

/// Coordinador principal del panel ejecutivo para Super Usuario / Admin.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  String _selectedNavItem = 'Dashboard';
  DateTime? _exportFrom;
  DateTime? _exportTo;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedArea;

  @override
  void initState() {
    super.initState();
    _exportFrom = DateTime.now().subtract(const Duration(days: 30));
    _exportTo = DateTime.now();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Filtra asistencias por nombre, cédula o tipo de marcación.
  List<AttendanceModel> _filtered(List<AttendanceModel> all) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where((a) =>
            a.fullName.toLowerCase().contains(q) ||
            (a.cedulaEmpleado ?? '').toLowerCase().contains(q) ||
            a.tipo.toLowerCase().contains(q))
        .toList();
  }

  /// Abre la vista completa de exportación con previsualización y formato.
  Future<void> _exportExcel() async {
    final path = await showIosFloatingGlassSheet<String>(
      context: context,
      title: 'Exportar Asistencias',
      subtitle: 'Histórico consolidado de colaboradores',
      maxHeightFactor: 0.85,
      child: ExportPreviewSheet(
        fechaDesde: _exportFrom,
        fechaHasta: _exportTo,
      ),
    );
    if (path != null && mounted) {
      ref.read(exportPreviewViewModelProvider.notifier).reset();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Reporte exportado correctamente:\n$path'),
          backgroundColor: AppColors.systemGreen,
          duration: const Duration(seconds: 4),
        ));
    }
  }

  AppBar _buildAppBar() => AppBar(
        title: Text(
          _selectedNavItem,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        backgroundColor: context.cBackgroundSecondary,
        foregroundColor: context.cTextPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: () => ref.read(adminDashboardProvider.notifier).refresh(),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminDashboardProvider);
    final session = ref.watch(sessionControllerProvider);
    final adminName = session is SessionAuthenticated ? session.user.nombre : 'Admin';

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth > 1000;
    final isTablet = screenWidth > 700 && screenWidth <= 1000;
    final filteredRecords = _filtered(state.attendances);

    return Scaffold(
      backgroundColor: context.cBackground,
      appBar: isDesktop ? null : _buildAppBar(),
      drawer: isDesktop
          ? null
          : Drawer(
              backgroundColor: context.cBackgroundSecondary,
              child: SafeArea(
                child: AdminDashboardSidebar(
                  selectedNavItem: _selectedNavItem,
                  onNavItemSelected: (v) => setState(() => _selectedNavItem = v),
                  onLogout: () => confirmLogout(context, ref),
                ),
              ),
            ),
      body: Row(
        children: [
          if (isDesktop)
            AdminDashboardSidebar(
              selectedNavItem: _selectedNavItem,
              onNavItemSelected: (v) => setState(() => _selectedNavItem = v),
              onLogout: () => confirmLogout(context, ref),
            ),
          Expanded(
            child: Column(
              children: [
                if (isDesktop)
                  AdminDashboardHeader(
                    adminName: adminName,
                    state: state,
                    searchController: _searchController,
                    onSearchChanged: (v) => setState(() => _searchQuery = v),
                    onRefresh: () =>
                        ref.read(adminDashboardProvider.notifier).refresh(),
                  ),
                Expanded(
                  child: _selectedNavItem == 'Dashboard'
                      ? AdminDashboardOverview(
                          state: state,
                          records: filteredRecords,
                          isDesktop: isDesktop,
                          isTablet: isTablet,
                          exportFrom: _exportFrom,
                          exportTo: _exportTo,
                          onFromChanged: (d) =>
                              setState(() => _exportFrom = d),
                          onToChanged: (d) => setState(() => _exportTo = d),
                          onExportExcel: _exportExcel,
                          onRegisterUser: () async {
                            final ok = await WorkerDialog.open(context);
                            if (ok == true && mounted) ref.read(adminDashboardProvider.notifier).refresh();
                          },
                          onGenerateQr: () =>
                              showGenerateQrDialog(context, ref),
                          onRefresh: () => ref
                              .read(adminDashboardProvider.notifier)
                              .refresh(),
                        )
                      : AdminAttendancesAreaView(
                          isLoading: state.isLoading,
                          records: filteredRecords,
                          selectedArea: _selectedArea,
                          onAreaSelected: (area) =>
                              setState(() => _selectedArea = area),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
