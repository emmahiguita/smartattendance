// ============================================================================
// ARCHIVO: excel_exporter.dart
// QUÉ HACE: Exporta reportes de asistencia en formato Excel/CSV desde el
//           backend o mediante respaldo local SQLite en modo sin conexión.
// PARA QUÉ SIRVE: Permite descargar y abrir reportes desde el panel admin.
// CÓMO FUNCIONA: Intenta descargar bytes vía Dio; ante `DioException` delega
//                la generación CSV a `excel_local_csv_builder.dart`.
// POR QUÉ: Aplica SRP y mantiene el servicio bajo 199 líneas físicas.
// ============================================================================

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../exceptions/app_exception.dart';
import '../localstore/local_database_service.dart';
import '../logging/app_logger.dart';
import 'excel_local_csv_builder.dart';

/// Servicio de exportación de asistencias a Excel o CSV local.
final class ExcelExporter {
  const ExcelExporter(this._dio, {LocalDatabaseService? localDb})
      : _localDb = localDb;

  final Dio _dio;
  final LocalDatabaseService? _localDb;

  /// Descarga el reporte remoto o genera CSV local y lo abre en el sistema.
  Future<String> exportAndOpen({Map<String, dynamic>? queryParameters}) async {
    try {
      final params = (queryParameters == null || queryParameters.isEmpty)
          ? null
          : queryParameters;
      final isCsv = params != null && params['formato'] == 'csv';
      final ext = isCsv ? 'csv' : 'xlsx';

      final response = await _dio.get<List<int>>(
        '/attendance/export/excel',
        queryParameters: params,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(minutes: 2),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw UnknownException(message: 'Respuesta vacía del servidor.');
      }

      Directory dir;
      try {
        dir = await getApplicationDocumentsDirectory();
      } catch (_) {
        dir = await getTemporaryDirectory();
      }

      final file = File('${dir.path}/asistencias_${DateTime.now().millisecondsSinceEpoch}.$ext');
      await file.writeAsBytes(bytes, flush: true);
      await _openFileSafe(file.path);
      return file.path;
    } on DioException catch (_) {
      AppLogger.info('Offline mode: generating CSV report from local data');
      final path = await buildLocalAttendanceCsv(
        localDb: _localDb,
        fechaDesde: queryParameters?['fecha_desde'] as String?,
        fechaHasta: queryParameters?['fecha_hasta'] as String?,
      );
      await _openFileSafe(path);
      return path;
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(
        message: 'Error al exportar: ${e.toString().replaceFirst('Exception: ', '')}',
        originalError: e,
      );
    }
  }

  Future<void> _openFileSafe(String path) async {
    try {
      await launchUrl(Uri.file(path), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
}
