// ============================================================================
// ARCHIVO: premium_attendance_table_row.dart
// QUÉ HACE: Renderiza las filas ordenadas (top 15) y el hover interactivo de
//           la tabla ejecutiva de asistencias recientes.
// PARA QUÉ SIRVE: Desacopla la lógica de filas de `premium_attendance_table.dart`.
// CÓMO FUNCIONA: Ordena descendentemente por fecha/hora y aplica entrada
//                escalonada respetando preferencias de movimiento reducido.
// POR QUÉ: Cumple SRP y mantiene cada archivo por debajo de 199 líneas.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/attendance_type.dart';
import '../../../../core/utils/time_format.dart';
import '../../data/models/attendance_model.dart';

/// Lista ordenada de hasta 15 filas recientes de asistencia.
class PremiumAttendanceTableRows extends StatelessWidget {
  const PremiumAttendanceTableRows({super.key, required this.attendances});
  final List<AttendanceModel> attendances;

  @override
  Widget build(BuildContext context) {
    final sorted = List<AttendanceModel>.from(attendances)
      ..sort((a, b) {
        final dateCompare = b.fecha.compareTo(a.fecha);
        return dateCompare != 0 ? dateCompare : b.hora.compareTo(a.hora);
      });
    final display = sorted.take(15).toList();
    final disableAnims = MediaQuery.disableAnimationsOf(context);

    return Column(
      children: display.asMap().entries.map((entry) {
        final row = _AttendanceRowWidget(data: entry.value);
        if (disableAnims) return row;
        return row
            .animate()
            .fadeIn(delay: Duration(milliseconds: 30 * entry.key), duration: 300.ms)
            .slideX(begin: 0.02, end: 0, curve: Curves.easeOutCubic);
      }).toList(),
    );
  }
}

class _AttendanceRowWidget extends StatefulWidget {
  const _AttendanceRowWidget({required this.data});
  final AttendanceModel data;

  @override
  State<_AttendanceRowWidget> createState() => _AttendanceRowWidgetState();
}

class _AttendanceRowWidgetState extends State<_AttendanceRowWidget> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final dateFmt = DateFormat('dd/MM/yyyy');
    final info = attendanceTypeInfo(d.tipo);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: _hover ? AppColors.primary.withValues(alpha: 0.03) : Colors.transparent,
          border: Border(bottom: BorderSide(color: context.cBorder, width: 0.5)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        d.fullName.isNotEmpty ? d.fullName[0].toUpperCase() : '?',
                        style: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.fullName,
                          style: TextStyle(color: context.cTextPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (d.cedulaEmpleado != null)
                          Text('C.C. ${d.cedulaEmpleado}', style: TextStyle(color: context.cTextTertiary, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: info.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(info.label, style: TextStyle(color: info.color, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                dateFmt.format(d.fecha),
                style: TextStyle(color: context.cTextSecondary, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                formatTimeOfDay(context, d.hora.toLocal()),
                style: TextStyle(color: context.cTextPrimary, fontSize: 13, fontFamily: 'monospace', fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
