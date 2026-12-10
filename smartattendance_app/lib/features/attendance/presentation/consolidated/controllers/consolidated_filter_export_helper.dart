// ============================================================================
// ARCHIVO: consolidated_filter_export_helper.dart
// QUÉ HACE: Funciones puras de filtrado/ordenamiento en memoria y exportación
//           XLSX/CSV compartida para el Consolidado de Asistencias.
// PARA QUÉ SIRVE: Desacopla lógica de transformación y exportación del
//                 `ConsolidatedAttendanceController`.
// CÓMO FUNCIONA: Filtra por zona, estado y búsqueda, ordena por columna y
//                genera archivo con `SharePlus` o `launchUrl`.
// POR QUÉ: Cumple SRP y mantiene el controlador bajo 199 líneas físicas.
// ============================================================================

import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../photo_attendance/data/photo_exporter.dart';
import '../../../../photo_attendance/data/photo_xlsx_exporter.dart';
import '../../../../photo_attendance/domain/photo_record.dart';
import '../../viewmodels/export_preview_state.dart';
import '../models/consolidated_record.dart';
import 'consolidated_attendance_state.dart';

/// Filtra y ordena registros consolidados según el estado actual de filtros.
List<ConsolidatedRecord> filterAndSortConsolidatedRecords(
  ConsolidatedAttendanceState state,
) {
  final query = state.searchQuery.trim().toLowerCase();
  final zone = state.selectedZone;
  final status = state.selectedStatus;

  final filtered = state.allRecords.where((r) {
    if (zone != null && r.zona != zone) return false;
    if (status != null && r.estado != status) return false;
    if (query.isNotEmpty) {
      final match = r.colaborador.toLowerCase().contains(query) ||
          r.cedula.toLowerCase().contains(query) ||
          r.zona.toLowerCase().contains(query);
      if (!match) return false;
    }
    return true;
  }).toList();

  filtered.sort((a, b) {
    final cmp = switch (state.sortColumn) {
      ConsolidatedSortColumn.colaborador => a.colaborador.compareTo(b.colaborador),
      ConsolidatedSortColumn.fecha => a.fecha.compareTo(b.fecha),
      ConsolidatedSortColumn.entrada => a.entrada.compareTo(b.entrada),
      ConsolidatedSortColumn.salida => a.salida.compareTo(b.salida),
      ConsolidatedSortColumn.horas => a.horas.compareTo(b.horas),
      ConsolidatedSortColumn.extras => a.extras.compareTo(b.extras),
      ConsolidatedSortColumn.zona => a.zona.compareTo(b.zona),
    };
    return state.sortAscending ? cmp : -cmp;
  });

  return filtered;
}

/// Exporta las jornadas seleccionadas a XLSX o CSV y abre el diálogo de envío.
Future<String> exportConsolidatedDays({
  required ConsolidatedAttendanceState state,
  required ExportFormat format,
  required ExportScope scope,
}) async {
  final List<PhotoDay> targetDays = switch (scope) {
    ExportScope.all => state.allRecords.map((r) => r.rawDay).toList(),
    ExportScope.filtered => state.filteredRecords.map((r) => r.rawDay).toList(),
    ExportScope.selected => state.allRecords
        .where((r) => state.selectedIds.contains(r.journeyId))
        .map((r) => r.rawDay)
        .toList(),
  };

  if (targetDays.isEmpty) {
    throw StateError('No hay registros seleccionados para exportar.');
  }

  final path = format == ExportFormat.xlsx
      ? await PhotoXlsxExporter().exportSpecificDays(targetDays)
      : await PhotoExporter.exportSpecificDays(targetDays);

  try {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(path)], text: 'Consolidado de Asistencias BuenTiempo'),
    );
  } catch (_) {
    try {
      await launchUrl(Uri.file(path), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
  return path;
}
