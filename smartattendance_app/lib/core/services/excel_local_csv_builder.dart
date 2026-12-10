// ============================================================================
// ARCHIVO: excel_local_csv_builder.dart
// QUÉ HACE: Genera un archivo CSV UTF-8 con BOM a partir de registros locales
//           SQLite agrupados por empleado y fecha, con cálculo de horas.
// PARA QUÉ SIRVE: Respaldo offline cuando no hay conexión con el backend.
// CÓMO FUNCIONA: Filtra por rango, agrupa por `(usuario_id, fecha)`, calcula
//                tiempos laborados y escribe el archivo en almacenamiento local.
// POR QUÉ: Desacopla la lógica de transformación CSV de `ExcelExporter` (< 199 lín).
// ============================================================================

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import '../exceptions/app_exception.dart';
import '../localstore/local_database_service.dart';

/// Construye y guarda un CSV local compatible con Excel desde SQLite.
Future<String> buildLocalAttendanceCsv({
  required LocalDatabaseService? localDb,
  String? fechaDesde,
  String? fechaHasta,
}) async {
  if (localDb == null) {
    throw UnknownException(message: 'No hay datos locales para exportar.');
  }
  final rawRows = await localDb.getAllAttendanceHistory();
  if (rawRows.isEmpty) {
    throw UnknownException(message: 'No hay registros de asistencia locales.');
  }

  final desde = fechaDesde != null ? DateTime.tryParse(fechaDesde) : null;
  final hasta = fechaHasta != null ? DateTime.tryParse(fechaHasta) : null;
  final filtered = rawRows.where((row) {
    final raw = row['fecha'] as String?;
    final d = raw != null ? DateTime.tryParse(raw) : null;
    if (d == null) return false;
    if (desde != null && d.isBefore(desde)) return false;
    if (hasta != null && d.isAfter(hasta.add(const Duration(days: 1)))) return false;
    return true;
  }).toList();

  if (filtered.isEmpty) {
    final rango = desde != null || hasta != null ? ' en el rango seleccionado' : '';
    throw UnknownException(message: 'No hay registros$rango para exportar.');
  }

  final grouped = <(int, String), List<Map<String, dynamic>>>{};
  for (final r in filtered) {
    grouped.putIfAbsent((r['usuario_id'] as int, r['fecha'] as String), () => []).add(r);
  }
  for (final recs in grouped.values) {
    recs.sort((a, b) => (a['hora'] as String).compareTo(b['hora'] as String));
  }

  final dir = await _resolveExportDir();
  final file = File('${dir.path}/asistencias_${DateTime.now().millisecondsSinceEpoch}.csv');
  final sink = file.openWrite(encoding: utf8);
  sink.write('\uFEFF');
  sink.writeln('Nombre,Cédula,Cargo,Fecha,Entrada,Salida Almuerzo,Regreso Almuerzo,Salida Final,Horas Laboradas,Estado');

  final sortedKeys = grouped.keys.toList()
    ..sort((a, b) {
      final cmp = a.$2.compareTo(b.$2);
      return cmp != 0 ? cmp : a.$1.compareTo(b.$1);
    });

  for (final key in sortedKeys) {
    sink.writeln(_formatCsvRow(grouped[key]!, key.$2));
  }

  await sink.flush();
  await sink.close();
  return file.path;
}

Future<Directory> _resolveExportDir() async {
  try {
    return await getApplicationDocumentsDirectory();
  } catch (_) {
    return getTemporaryDirectory();
  }
}

String _formatCsvRow(List<Map<String, dynamic>> recs, String fecha) {
  final nombre = '${recs.first['nombre'] ?? ''} ${recs.first['apellido'] ?? ''}'.trim();
  final cedula = recs.first['cedula'] as String? ?? '';
  final cargo = _escapeCsv(recs.first['cargo'] as String? ?? '');
  final times = <String, String>{};
  for (final r in recs) {
    times[r['tipo'] as String] = _truncateHora(r['hora'] as String);
  }

  final entrada = times['entrada'] ?? '-';
  final salAlm = times['salida_almuerzo'] ?? '-';
  final regAlm = times['regreso_almuerzo'] ?? '-';
  final salida = times['salida'] ?? '-';

  var totalMin = 0;
  if (times.containsKey('entrada') && times.containsKey('salida_almuerzo')) {
    totalMin += _diffMinutes(times['entrada']!, times['salida_almuerzo']!);
  } else if (times.containsKey('entrada') && times.containsKey('salida') && !times.containsKey('salida_almuerzo')) {
    totalMin += _diffMinutes(times['entrada']!, times['salida']!);
  }
  if (times.containsKey('regreso_almuerzo') && times.containsKey('salida')) {
    totalMin += _diffMinutes(times['regreso_almuerzo']!, times['salida']!);
  }

  final horas = totalMin > 0 ? '${totalMin ~/ 60}h ${(totalMin % 60).toString().padLeft(2, '0')}m' : '-';
  final estado = times.containsKey('salida') ? 'Finalizado' : (times.containsKey('entrada') ? 'Trabajando' : 'Ausente');
  return '${_escapeCsv(nombre)},${_escapeCsv(cedula)},$cargo,${_formatDate(fecha)},$entrada,$salAlm,$regAlm,$salida,$horas,$estado';
}

String _truncateHora(String h) {
  final p = h.split(':');
  return p.length >= 2 ? '${p[0]}:${p[1]}' : h;
}

String _formatDate(String raw) {
  final p = raw.split('-');
  return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : raw;
}

int _diffMinutes(String from, String to) {
  int mins(String t) {
    final p = t.split(':');
    return (int.tryParse(p[0]) ?? 0) * 60 + (int.tryParse(p[1]) ?? 0);
  }
  final diff = mins(to) - mins(from);
  return diff > 0 ? diff : 0;
}

String _escapeCsv(String value) =>
    (value.contains(',') || value.contains('"') || value.contains('\n'))
        ? '"${value.replaceAll('"', '""')}"'
        : value;
