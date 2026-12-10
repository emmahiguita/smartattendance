// ============================================================================
// ARCHIVO: consolidated_attendance_controller.dart
// CAPA: Presentation / Consolidated / Controllers
// QUÉ HACE: StateNotifier de Riverpod para consulta, creación manual, edición,
//           selección y exportación del Consolidado de Asistencias.
// PARA QUÉ SIRVE: Orquesta el estado reactivo de la pantalla Consolidado.
// CÓMO FUNCIONA: Consulta `ConsolidatedAttendanceRepository` y delega filtro,
//                ordenamiento y exportación a `consolidated_filter_export_helper.dart`.
// POR QUÉ: Aplica SRP, Clean Architecture y límite < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../photo_attendance/domain/local_actor.dart';
import '../../../../photo_attendance/presentation/local_providers.dart';
import '../../../data/consolidated_attendance_repository.dart';
import '../../viewmodels/export_preview_state.dart';
import '../models/consolidated_record.dart';
import 'consolidated_attendance_state.dart';
import 'consolidated_filter_export_helper.dart';

/// Controlador de estado del Consolidado de Asistencias.
class ConsolidatedAttendanceController
    extends StateNotifier<ConsolidatedAttendanceState> {
  ConsolidatedAttendanceController({
    required this.repository,
    required this.actor,
  }) : super(const ConsolidatedAttendanceState());

  final ConsolidatedAttendanceRepository repository;
  final LocalActor actor;

  /// Carga jornadas desde SQLite y lista de sedes disponibles.
  Future<void> loadData({DateTime? start, DateTime? end}) async {
    if (!mounted) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final days = await repository.fetchDays(from: start, to: end);
      final zones = await repository.fetchAvailableZones();
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        allRecords: days.map(ConsolidatedRecord.fromPhotoDay).toList(),
        availableZones: zones,
        startDate: start,
        endDate: end,
      );
      _applyFiltersAndSort();
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: 'Error al consultar asistencias: $e');
    }
  }

  void setSearch(String query) {
    state = state.copyWith(searchQuery: query);
    _applyFiltersAndSort();
  }

  void setZone(String? zone) {
    state = state.copyWith(selectedZone: zone, clearZone: zone == null);
    _applyFiltersAndSort();
  }

  void setStatus(String? status) {
    state = state.copyWith(selectedStatus: status, clearStatus: status == null);
    _applyFiltersAndSort();
  }

  void setDateRange(DateTime? start, DateTime? end) {
    state = state.copyWith(
      startDate: start,
      clearStartDate: start == null,
      endDate: end,
      clearEndDate: end == null,
    );
    loadData(start: start, end: end);
  }

  void setSort(ConsolidatedSortColumn column) {
    state = state.sortColumn == column
        ? state.copyWith(sortAscending: !state.sortAscending)
        : state.copyWith(sortColumn: column, sortAscending: true);
    _applyFiltersAndSort();
  }

  void toggleRowSelection(String journeyId) {
    final next = Set<String>.from(state.selectedIds);
    next.contains(journeyId) ? next.remove(journeyId) : next.add(journeyId);
    state = state.copyWith(selectedIds: next);
  }

  void toggleSelectAll() {
    state = state.copyWith(
      selectedIds: state.selectedIds.length == state.filteredRecords.length
          ? const {}
          : state.filteredRecords.map((r) => r.journeyId).toSet(),
    );
  }

  void clearSelection() => state = state.copyWith(selectedIds: const {});

  void clearFilters() {
    state = state.copyWith(
      searchQuery: '',
      clearZone: true,
      clearStatus: true,
      clearStartDate: true,
      clearEndDate: true,
    );
    loadData();
  }

  Future<List<Map<String, dynamic>>> getWorkers() => repository.fetchWorkersList();

  void _applyFiltersAndSort() {
    state = state.copyWith(filteredRecords: filterAndSortConsolidatedRecords(state));
  }

  /// Crea una nueva jornada de asistencia manual en SQLite.
  Future<bool> createManualRecord({
    required int workerId, required DateTime workDate, required TimeOfDay entradaTime,
    TimeOfDay? salidaTime, required String zoneName, required String status,
    required int? approvedSeconds, required String reason,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await repository.createManualAttendance(
        workerId: workerId, workDate: workDate, entradaTime: entradaTime, salidaTime: salidaTime,
        zoneName: zoneName, status: status, approvedSeconds: approvedSeconds, reason: reason, adminDocument: actor.document,
      );
      await loadData(start: state.startDate, end: state.endDate);
      return true;
    } catch (e) {
      if (mounted) state = state.copyWith(isLoading: false, errorMessage: 'Error al registrar asistencia: $e');
      return false;
    }
  }

  /// Aplica la corrección administrativa sobre una jornada existente.
  Future<bool> saveCorrection({
    required String journeyId, required String? newZone, required String newStatus,
    required int? newApprovedSeconds, required String reason, DateTime? newDate,
    TimeOfDay? newEntradaTime, TimeOfDay? newSalidaTime, int? newWorkerId,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await repository.applyCorrection(
        journeyId: journeyId, newZone: newZone, newStatus: newStatus, newApprovedSeconds: newApprovedSeconds,
        reason: reason, adminDocument: actor.document, newDate: newDate,
        newEntradaTime: newEntradaTime, newSalidaTime: newSalidaTime, newWorkerId: newWorkerId,
      );
      if (!mounted) return true;
      await loadData(start: state.startDate, end: state.endDate);
      return true;
    } catch (e) {
      if (mounted) state = state.copyWith(isLoading: false, errorMessage: 'Error al corregir: $e');
      return false;
    }
  }

  /// Exporta a Excel o CSV según el alcance especificado.
  Future<String?> export({required ExportFormat format, required ExportScope scope}) async {
    state = state.copyWith(isExporting: true, clearError: true);
    try {
      final path = await exportConsolidatedDays(state: state, format: format, scope: scope);
      if (mounted) state = state.copyWith(isExporting: false);
      return path;
    } catch (e) {
      if (mounted) state = state.copyWith(isExporting: false, errorMessage: 'Fallo al exportar: $e');
      return null;
    }
  }
}

final consolidatedRepositoryProvider = Provider<ConsolidatedAttendanceRepository>((ref) {
  return ConsolidatedAttendanceRepository(
    database: ref.watch(localPhotoDatabaseProvider),
    actor: ref.watch(localActorProvider),
  );
});

final consolidatedAttendanceControllerProvider = StateNotifierProvider<
    ConsolidatedAttendanceController, ConsolidatedAttendanceState>((ref) {
  return ConsolidatedAttendanceController(
    repository: ref.watch(consolidatedRepositoryProvider),
    actor: ref.watch(localActorProvider),
  );
});
