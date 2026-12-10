// ============================================================================
// ARCHIVO: consolidated_table_row.dart
// CAPA: Presentation / Consolidated / Widgets
// QUÉ HACE: Construye una fila interactiva `DataRow` para la tabla consolidada.
// CÓMO FUNCIONA: Mapea cada celda permitiendo editar al pulsar en ella o en el lápiz.
// POR QUÉ: Permite editar la información completa con un solo toque y alto contraste
//          en modo oscuro OLED (< 195 líneas).
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_theme.dart';
import '../models/consolidated_record.dart';

class ConsolidatedTableRow {
  const ConsolidatedTableRow._();

  static DataCell _textCell(
    double width,
    String text, {
    required VoidCallback onTap,
    required TextStyle style,
    int? maxLines,
  }) =>
      DataCell(
        onTap: onTap,
        SizedBox(
          width: width,
          child: Text(
            text,
            style: style,
            maxLines: maxLines,
            overflow: maxLines != null ? TextOverflow.ellipsis : null,
          ),
        ),
      );

  /// QUÉ HACE: Crea la fila `DataRow` con celdas legibles e interactivas.
  static DataRow build({
    required BuildContext context,
    required ConsolidatedRecord record,
    required bool isSelected,
    required bool isEven,
    required ValueChanged<String> onToggleSelect,
    required ValueChanged<ConsolidatedRecord> onEdit,
  }) {
    final isDark = context.isDark;
    final statusColor = record.estado == 'Anulada'
        ? AppColors.systemRed
        : (record.estado == 'Cerrada' ? AppColors.success : AppColors.warning);
    void edit() => onEdit(record);

    return DataRow(
      selected: isSelected,
      color: WidgetStateProperty.resolveWith<Color?>((_) {
        if (isSelected) return isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.06);
        if (isEven) return isDark ? Colors.white.withValues(alpha: 0.02) : Colors.black.withValues(alpha: 0.015);
        return Colors.transparent;
      }),
      onSelectChanged: (_) => onToggleSelect(record.journeyId),
      cells: [
        DataCell(SizedBox(
          width: 30,
          child: Checkbox(
            value: isSelected,
            onChanged: (_) => onToggleSelect(record.journeyId),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        )),
        DataCell(
          onTap: edit,
          SizedBox(
            width: 165,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(record.colaborador, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.cTextPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(record.cargo, style: TextStyle(fontSize: 10, color: context.cTextSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
        _textCell(110, record.cedula, onTap: edit, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: context.cTextPrimary, fontFeatures: const [FontFeature.tabularFigures()])),
        _textCell(175, record.zona, onTap: edit, maxLines: 1, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: context.cTextPrimary)),
        _textCell(90, record.fechaFormatted, onTap: edit, style: TextStyle(fontSize: 11, color: context.cTextPrimary)),
        _textCell(80, record.entrada, onTap: edit, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: record.entrada != '-' ? AppColors.success : context.cTextSecondary)),
        _textCell(80, record.salida, onTap: edit, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: record.salida != '-' ? context.cTextPrimary : context.cTextSecondary)),
        _textCell(75, record.horas, onTap: edit, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: context.cTextPrimary)),
        _textCell(80, record.extras, onTap: edit, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: record.extras != '0h 00m' ? AppColors.warning : context.cTextSecondary)),
        DataCell(
          onTap: edit,
          SizedBox(
            width: 85,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(6)),
              child: Text(record.estado, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: statusColor), textAlign: TextAlign.center),
            ),
          ),
        ),
        DataCell(SizedBox(
          width: 44,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(28, 28),
            onPressed: edit,
            child: Icon(CupertinoIcons.pencil_circle_fill, size: 22, color: context.cTextPrimary),
          ),
        )),
      ],
    );
  }
}
