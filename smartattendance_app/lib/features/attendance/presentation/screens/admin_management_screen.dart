// ============================================================================
// ARCHIVO: admin_management_screen.dart
// QUÉ HACE: Orquesta el módulo de Super Usuario (Equipos, Personal, Horarios,
//           Extras) bajo control RBAC estricto y despeje seguro sobre el dock.
// PARA QUÉ SIRVE: Centraliza la gestión administrativa diaria en una vista
//                 adaptativa sin solapamientos ni distorsión tipográfica.
// CÓMO FUNCIONA: Usa `CupertinoSlidingSegmentedControl` con `FittedBox` para
//                evitar truncamiento, `FadeTransition` y `dockClearance`.
// POR QUÉ: Garantiza modo oscuro azul noche, cero filas bajo el dock (< 199 lín).
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../photo_attendance/presentation/admin_unlock_button.dart';
import '../../../photo_attendance/presentation/local_providers.dart';
import '../widgets/home_navigation_bar.dart';
import '../widgets/hr_overtime_tab.dart';
import '../widgets/hr_reports_tab.dart';
import '../widgets/hr_schedules_tab.dart';
import '../widgets/hr_staff_tab.dart';

/// Pantalla principal de gestión administrativa para roles Super Usuario / Admin.
class AdminManagementScreen extends ConsumerStatefulWidget {
  const AdminManagementScreen({super.key});
  @override
  ConsumerState<AdminManagementScreen> createState() =>
      _AdminManagementScreenState();
}

class _AdminManagementScreenState extends ConsumerState<AdminManagementScreen>
    with SingleTickerProviderStateMixin {
  int _selectedTab = 0;
  String? _staffFilter;
  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 170),
      value: 1.0,
    );
    _fadeAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  /// Etiqueta adaptable de cada segmento que previene distorsión o overflow.
  Widget _tab(int index, String label) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 3),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            style: TextStyle(
              fontSize: 12,
              fontWeight:
                  _selectedTab == index ? FontWeight.w700 : FontWeight.w500,
              color: context.cTextPrimary,
            ),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final actor = ref.watch(localActorProvider);
    if (!actor.isAdmin) {
      return Center(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            HomeNavigationBar.dockClearance(context),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                CupertinoIcons.lock_shield,
                size: 38,
                color: context.cTextSecondary,
              ),
              const SizedBox(height: 12),
              Text(
                'Acceso de administración',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: context.cTextPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Necesitas permisos de gestión para configurar equipos, personal y horarios.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: context.cTextSecondary),
              ),
              const SizedBox(height: 14),
              const AdminUnlockButton(),
            ],
          ),
        ),
      );
    }

    final bottomClearance = HomeNavigationBar.dockClearance(context);

    return ColoredBox(
      color: context.cBackground,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1020),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(16, 10, 16, bottomClearance),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CupertinoSlidingSegmentedControl<int>(
                  groupValue: _selectedTab,
                  backgroundColor: context.isDark
                      ? const Color(0xFF0E1B2E)
                      : const Color(0xFFF2F2F7),
                  thumbColor: context.isDark
                      ? const Color(0xFF1D3557)
                      : Colors.white,
                  children: {
                    0: _tab(0, 'Equipos'),
                    1: _tab(1, 'Personal'),
                    2: _tab(2, 'Horarios'),
                    3: _tab(3, 'Extras'),
                  },
                  onValueChanged: (value) {
                    if (value != null && value != _selectedTab) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedTab = value);
                      if (!MediaQuery.disableAnimationsOf(context)) {
                        _fadeCtrl.forward(from: 0.0);
                      }
                    }
                  },
                ),
                const SizedBox(height: 10),
                Divider(height: 1, thickness: 0.5, color: context.cBorder),
                const SizedBox(height: 10),
                FadeTransition(
                  opacity: _fadeAnim,
                  child: switch (_selectedTab) {
                    0 => const HrReportsTab(key: ValueKey('reports')),
                    1 => HrStaffTab(
                        key: const ValueKey('staff'),
                        selectedFilter: _staffFilter,
                        onFilterChanged: (filter) =>
                            setState(() => _staffFilter = filter),
                      ),
                    2 => const HrSchedulesTab(key: ValueKey('schedules')),
                    _ => const HrOvertimeTab(key: ValueKey('overtime')),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
