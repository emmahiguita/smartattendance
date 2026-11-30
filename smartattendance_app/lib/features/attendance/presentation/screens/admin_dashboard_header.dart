// ============================================================================
// ARCHIVO: admin_dashboard_header.dart
// QUÉ HACE: Barra superior del dashboard administrativo en modo escritorio con
//           búsqueda en tiempo real, estado de sincronización y perfil.
// PARA QUÉ SIRVE: Permite filtrar registros y monitorear conexión sin acoplar
//                 el encabezado al estado global de Riverpod.
// CÓMO FUNCIONA: Recibe `AdminDashboardState` y callbacks desde el padre;
//                usa `PulseAlert` solo cuando existe error de red/servidor.
// POR QUÉ: Cumple SRP, elimina animación gratuita de entrada y mantiene < 199 lín.
// ============================================================================

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/premium_animations.dart';
import '../viewmodels/admin_dashboard_viewmodel.dart';

/// Encabezado del panel administrativo con búsqueda, estado y perfil.
class AdminDashboardHeader extends StatelessWidget {
  const AdminDashboardHeader({
    super.key,
    required this.adminName,
    required this.state,
    required this.searchController,
    required this.onSearchChanged,
    required this.onRefresh,
  });

  final String adminName;
  final AdminDashboardState state;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      decoration: BoxDecoration(
        color: context.cBackgroundSecondary,
        border: Border(bottom: BorderSide(color: context.cBorder, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(child: _SearchField(controller: searchController, onChanged: onSearchChanged)),
          const SizedBox(width: 24),
          _StatusIndicator(hasError: state.error != null),
          const SizedBox(width: 20),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sync, color: context.cTextSecondary, size: 16),
              const SizedBox(width: 6),
              Text(
                'Sync: ${state.lastSyncLabel}',
                style: TextStyle(color: context.cTextSecondary, fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(width: 16),
          IconButton(onPressed: onRefresh, icon: const Icon(Icons.refresh, size: 20), tooltip: 'Actualizar datos'),
          const SizedBox(width: 12),
          _ProfileBadge(adminName: adminName),
        ],
      ),
    );
  }
}

/// Campo de búsqueda en tiempo real para filtrar empleados o registros.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: context.cSurface,
        border: Border.all(color: context.cBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(color: context.cTextPrimary, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Buscar empleados, reportes...',
          hintStyle: TextStyle(color: context.cTextSecondary, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: context.cTextSecondary, size: 20),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }
}

/// Indicador de estado del sistema con pulso discreto únicamente ante error.
class _StatusIndicator extends StatelessWidget {
  const _StatusIndicator({required this.hasError});

  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final color = hasError ? AppColors.systemRed : AppColors.systemGreen;
    return PulseAlert(
      isActive: hasError,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Text(
              hasError ? 'Error' : 'Sistema Online',
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

/// Insignia de perfil del administrador con inicial y rol.
class _ProfileBadge extends StatelessWidget {
  const _ProfileBadge({required this.adminName});

  final String adminName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.cBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: context.cPrimary,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              adminName.isNotEmpty ? adminName[0].toUpperCase() : 'A',
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(adminName, style: TextStyle(color: context.cTextPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
              Text('Administrador', style: TextStyle(color: context.cTextSecondary, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}
