// ============================================================================
// ARCHIVO: premium_attendance_table.dart
// QUÉ HACE: Tabla ejecutiva de asistencias recientes con cabecera, conteo de
//           registros, estado vacío y filas delegadas.
// PARA QUÉ SIRVE: Visualiza las últimas marcas en el panel administrativo.
// CÓMO FUNCIONA: Estructura cabecera, columnas y delega filas a
//                `PremiumAttendanceTableRows`.
// POR QUÉ: Aplica SRP y cumple límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/attendance_model.dart';
import 'premium_attendance_table_row.dart';

/// Tabla ejecutiva de asistencias recientes del panel administrativo.
class PremiumAttendanceTable extends StatelessWidget {
  final List<AttendanceModel> attendances;

  const PremiumAttendanceTable({super.key, required this.attendances});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cSurface,
        border: Border.all(color: context.cBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TableHeader(total: attendances.length),
          Divider(height: 1, color: context.cBorder),
          const _ColumnHeaders(),
          Divider(height: 1, color: context.cBorder),
          if (attendances.isEmpty)
            const _EmptyState()
          else
            PremiumAttendanceTableRows(attendances: attendances),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.total});
  final int total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Text(
            'Asistencias Recientes',
            style: TextStyle(color: context.cTextPrimary, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '$total registros',
              style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColumnHeaders extends StatelessWidget {
  const _ColumnHeaders();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      color: context.cBackground.withValues(alpha: 0.4),
      child: const Row(
        children: [
          Expanded(flex: 3, child: _ColLabel('EMPLEADO')),
          Expanded(flex: 2, child: _ColLabel('TIPO')),
          Expanded(flex: 2, child: _ColLabel('FECHA')),
          Expanded(flex: 2, child: _ColLabel('HORA')),
        ],
      ),
    );
  }
}

class _ColLabel extends StatelessWidget {
  const _ColLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(color: context.cTextTertiary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox, color: context.cTextTertiary, size: 40),
            const SizedBox(height: 12),
            Text(
              'No hay registros de asistencia',
              style: TextStyle(color: context.cTextSecondary, fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              'Los registros aparecerán cuando los empleados marquen asistencia.',
              style: TextStyle(color: context.cTextTertiary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
