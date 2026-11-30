// ============================================================================
// ARCHIVO: home_attendance_column.dart
// QUÉ HACE: Renderiza la columna operativa izquierda de Inicio (tarjeta de
//           marcación, horario pactado y grilla de estado GPS/geocerca).
// PARA QUÉ SIRVE: Desacopla la columna de asistencia de `home_dashboard_body.dart`.
// CÓMO FUNCIONA: Agrupa `ServiciudadHeroCard`, `HomeScheduleCard` y
//                `ServiciudadStatusGrid` separados por divisores finos.
// POR QUÉ: Cumple SRP y mantiene ambos archivos < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../photo_attendance/domain/work_schedule.dart';
import '../../domain/entities/attendance_entity.dart';
import 'home_schedule_card.dart';
import 'serviciudad_hero_card.dart';
import 'serviciudad_status_grid.dart';

/// Columna operativa de marcación, horario y estado GPS en Inicio.
class HomeAttendanceColumn extends StatelessWidget {
  const HomeAttendanceColumn({
    super.key,
    required this.records,
    required this.divider,
    required this.assignedOvertimeMinutes,
    this.schedule,
    this.isInsideZone,
    this.zoneName,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.zoneLat,
    this.zoneLng,
    this.zoneRadius,
    this.onSelectMark,
  });

  final List<AttendanceEntity> records;
  final Widget divider;
  final int assignedOvertimeMinutes;
  final WorkSchedule? schedule;
  final bool? isInsideZone;
  final String? zoneName;
  final double? latitude, longitude, accuracy, zoneLat, zoneLng, zoneRadius;
  final ValueChanged<String?>? onSelectMark;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 7),
          child: Text(
            'Registrar asistencia',
            style: TextStyle(
              fontSize: 16.0,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ),
        ServiciudadHeroCard(
          records: records,
          assignedOvertimeMinutes: assignedOvertimeMinutes,
          onTap: (tipo) => onSelectMark?.call(tipo),
        ),
        const SizedBox(height: 8),
        divider,
        HomeScheduleCard(
          schedule: schedule,
          assignedOvertimeMinutes: assignedOvertimeMinutes,
        ),
        divider,
        ServiciudadStatusGrid(
          records: records,
          isInsideZone: isInsideZone,
          zoneName: zoneName,
          latitude: latitude,
          longitude: longitude,
          accuracy: accuracy,
          zoneLat: zoneLat,
          zoneLng: zoneLng,
          zoneRadius: zoneRadius,
          assignedOvertimeMinutes: assignedOvertimeMinutes,
        ),
      ],
    );
  }
}
