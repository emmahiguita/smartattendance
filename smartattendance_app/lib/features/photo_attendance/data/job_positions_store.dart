// ============================================================================
// ARCHIVO: job_positions_store.dart
// QUÉ HACE: Gestiona la persistencia en SQLite de puestos personalizados
//           (`custom_job_positions`) y puestos habilitados por cuadrilla
//           (`crew_positions_<id>`), incluyendo alta, corrección y eliminación.
// CÓMO FUNCIONA: Lee y escribe JSON en `local_settings` y propaga cambios de
//                renombrado o borrado a todas las cuadrillas y trabajadores.
// POR QUÉ: Desacopla la lógica de puestos de `LocalAdminStore` (SRP < 140 líneas)
//          y permite corregir o quitar puestos sin dejar referencias huérfanas.
// ============================================================================

import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../../../core/utils/roles.dart';
import 'photo_database.dart';

class JobPositionsStore {
  JobPositionsStore({
    required this.database,
    required this.requireAdmin,
    required this.requireManagement,
    required this.getSetting,
    required this.saveSetting,
  });

  final PhotoDatabase database;
  final void Function() requireAdmin;
  final void Function() requireManagement;
  final Future<String?> Function(String name) getSetting;
  final Future<void> Function(String name, String value) saveSetting;

  /// QUÉ HACE: Obtiene los puestos personalizados creados por el Administrador.
  Future<List<String>> customJobPositions() async {
    final raw = await getSetting('custom_job_positions');
    if (raw == null || raw.isEmpty) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// QUÉ HACE: Crea un nuevo puesto laboral personalizado en SQLite.
  Future<List<String>> addCustomJobPosition(String position) async {
    requireAdmin();
    final clean = position.trim();
    if (clean.length < 2) {
      throw const FormatException('Ingresa un nombre válido para el puesto.');
    }
    final current = await customJobPositions();
    final exists = current.any((p) => p.toLowerCase() == clean.toLowerCase()) ||
        AppRoles.rolesForAdmin.any((p) => p.toLowerCase() == clean.toLowerCase());
    if (exists) {
      throw const FormatException('Ese puesto ya existe en la lista.');
    }
    final updated = [...current, clean];
    await saveSetting('custom_job_positions', jsonEncode(updated));
    return updated;
  }

  /// QUÉ HACE: Corrige (renombra) un puesto personalizado y sincroniza cuadrillas y personal.
  Future<List<String>> renameCustomJobPosition(
    String oldName,
    String newName,
  ) async {
    requireAdmin();
    final oldClean = oldName.trim();
    final newClean = newName.trim();
    if (newClean.length < 2) {
      throw const FormatException('Ingresa un nombre válido para el puesto.');
    }
    final current = await customJobPositions();
    final idx = current.indexWhere((p) => p.toLowerCase() == oldClean.toLowerCase());
    if (idx < 0) {
      throw const FormatException('Solo se pueden corregir puestos personalizados.');
    }
    final duplicate = current.asMap().entries.any(
          (e) => e.key != idx && e.value.toLowerCase() == newClean.toLowerCase(),
        ) ||
        AppRoles.rolesForAdmin.any((p) => p.toLowerCase() == newClean.toLowerCase());
    if (duplicate) {
      throw const FormatException('Ya existe un puesto con ese nombre.');
    }

    final updated = [...current]..[idx] = newClean;
    await saveSetting('custom_job_positions', jsonEncode(updated));
    await _syncCrewPositions(oldClean, replacement: newClean);
    final db = await database.database;
    await db.update('workers', {'job': newClean}, where: 'job=?', whereArgs: [oldClean]);
    return updated;
  }

  /// QUÉ HACE: Elimina un puesto personalizado y lo retira de las configuraciones de cuadrillas.
  Future<List<String>> deleteCustomJobPosition(String position) async {
    requireAdmin();
    final target = position.trim();
    final current = await customJobPositions();
    final updated = current.where((p) => p.toLowerCase() != target.toLowerCase()).toList();
    await saveSetting('custom_job_positions', jsonEncode(updated));
    await _syncCrewPositions(target, replacement: null);
    return updated;
  }

  /// QUÉ HACE: Obtiene los puestos habilitados en una cuadrilla.
  Future<List<String>> crewPositions(int? crewId) async {
    if (crewId != null) {
      final raw = await getSetting('crew_positions_$crewId');
      if (raw != null && raw.isNotEmpty) {
        try {
          final list = (jsonDecode(raw) as List).map((e) => e.toString()).toList();
          if (list.isNotEmpty) return list;
        } catch (_) {}
      }
    }
    final custom = await customJobPositions();
    return ['Operador', 'Colaborador', 'Operario', 'Promotor', 'Técnico de Campo', ...custom];
  }

  /// QUÉ HACE: Guarda los puestos habilitados para una cuadrilla específica.
  Future<void> saveCrewPositions(int crewId, List<String> positions) async {
    requireManagement();
    final clean = positions.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();
    await (await database.database).insert(
      'local_settings',
      {'name': 'crew_positions_$crewId', 'value': jsonEncode(clean)},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// QUÉ HACE: Actualiza o retira un puesto en todos los registros `crew_positions_*`.
  Future<void> _syncCrewPositions(String oldName, {required String? replacement}) async {
    final db = await database.database;
    final rows = await db.query('local_settings', where: "name LIKE 'crew_positions_%'");
    for (final row in rows) {
      final key = row['name'] as String;
      final raw = row['value'] as String? ?? '';
      try {
        final list = (jsonDecode(raw) as List).map((e) => e.toString()).toList();
        var changed = false;
        final next = <String>[];
        for (final item in list) {
          if (item.toLowerCase() == oldName.toLowerCase()) {
            changed = true;
            if (replacement != null && !next.contains(replacement)) next.add(replacement);
          } else if (!next.contains(item)) {
            next.add(item);
          }
        }
        if (changed) {
          final safe = next.isEmpty ? ['Operador'] : next;
          await db.insert(
            'local_settings',
            {'name': key, 'value': jsonEncode(safe)},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      } catch (_) {}
    }
  }
}
