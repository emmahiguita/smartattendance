// ============================================================================
// ARCHIVO: premium_area_section_card.dart
// QUÉ HACE: Renderiza la tarjeta de un área operativa con su encabezado,
//           contador de registros y filas compactas de asistencia.
// PARA QUÉ SIRVE: Separa el detalle de cada sección del listado maestro en
//                 `premium_area_sections.dart`.
// CÓMO FUNCIONA: Agrupa visualmente icono, nombre de área, badge de conteo y
//                filas formateadas con fecha y hora local.
// POR QUÉ: Aplica SRP y mantiene archivos por debajo de 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/attendance_type.dart';
import '../../../../core/utils/time_format.dart';
import '../../data/models/attendance_model.dart';

/// Tarjeta de registros agrupados para un área específica.
class AreaSectionCard extends StatelessWidget {
  const AreaSectionCard({
    super.key,
    required this.area,
    required this.records,
  });

  final String area;
  final List<AttendanceModel> records;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd/MM');
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: context.cSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.cBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AreaHeader(area: area, count: records.length),
          ...records.map((r) => _AreaRecordRow(record: r, dateFmt: dateFmt)),
        ],
      ),
    );
  }
}

class _AreaHeader extends StatelessWidget {
  const _AreaHeader({required this.area, required this.count});
  final String area;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        border: Border(bottom: BorderSide(color: context.cBorder)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.domain, size: 16, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              area,
              style: TextStyle(color: context.cTextPrimary, fontSize: 14, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _AreaRecordRow extends StatelessWidget {
  const _AreaRecordRow({required this.record, required this.dateFmt});
  final AttendanceModel record;
  final DateFormat dateFmt;

  @override
  Widget build(BuildContext context) {
    final info = attendanceTypeInfo(record.tipo);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.cBorder, width: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              record.fullName,
              style: TextStyle(color: context.cTextPrimary, fontSize: 13, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: info.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                info.label,
                style: TextStyle(color: info.color, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${dateFmt.format(record.fecha.toLocal())} · ${formatTimeOfDay(context, record.hora.toLocal())}',
              style: TextStyle(color: context.cTextSecondary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
