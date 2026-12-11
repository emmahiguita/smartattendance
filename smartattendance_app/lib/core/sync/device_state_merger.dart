// ============================================================================
// ARCHIVO: device_state_merger.dart
// QUÉ HACE: Fusiona (UPSERT por clave natural) las colecciones descargadas de
//           `/sync/state` dentro de las bases SQLite locales de la app.
// CÓMO FUNCIONA: Inserta o actualiza `usuarios_locales`, `work_zones`, `crews`,
//                `shift_templates` y `workers` resolviendo llaves foráneas.
// POR QUÉ: Mantiene `device_state_sync.dart` bajo 100 líneas y aplica SRP.
// ============================================================================

import 'package:sqflite/sqflite.dart';

/// Aplica el estado compartido remoto sobre las tablas SQLite locales.
Future<void> mergeRemoteStateIntoLocal({
  required Database localDb,
  required Database photoDb,
  required Map<String, dynamic> data,
}) async {
  await _mergeUsers(localDb, _asList(data['users']));
  final zoneIds = await _mergeZones(photoDb, _asList(data['work_zones']));
  final crewIds = await _mergeCrews(photoDb, _asList(data['crews']), zoneIds);
  await _mergeTemplates(photoDb, _asList(data['shift_templates']));
  await _mergeWorkers(photoDb, _asList(data['workers']), crewIds);
}

List<Map<String, dynamic>> _asList(dynamic raw) =>
    (raw as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

Future<void> _mergeUsers(Database db, List<Map<String, dynamic>> rows) async {
  for (final u in rows) {
    final cedula = (u['cedula'] ?? '').toString().trim();
    if (cedula.isEmpty) continue;
    final existing = await db.query('usuarios_locales', where: 'cedula=?', whereArgs: [cedula]);
    final payload = {
      'cedula': cedula,
      'nombre': (u['nombre'] ?? '').toString(),
      'apellido': (u['apellido'] ?? '').toString(),
      'correo': (u['correo'] ?? '').toString(),
      'cargo': (u['cargo'] ?? 'Operario').toString(),
      'telefono': (u['telefono'] ?? '').toString(),
      'is_admin': u['is_admin'] ?? 0,
      'password_hash': (u['password_hash'] ?? '').toString(),
    };
    if (existing.isEmpty) {
      await db.insert('usuarios_locales', payload, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await db.update('usuarios_locales', payload, where: 'cedula=?', whereArgs: [cedula]);
    }
  }
}

Future<Map<String, int>> _mergeZones(Database db, List<Map<String, dynamic>> rows) async {
  final map = <String, int>{};
  for (final z in rows) {
    final name = (z['name'] ?? '').toString().trim();
    if (name.isEmpty) continue;
    final existing = await db.query('work_zones', where: 'name=?', whereArgs: [name]);
    final payload = {
      'name': name,
      'latitude': (z['latitude'] as num?)?.toDouble() ?? 0.0,
      'longitude': (z['longitude'] as num?)?.toDouble() ?? 0.0,
      'radius_m': (z['radius_m'] as num?)?.toDouble() ?? 100.0,
      'address': z['address'],
    };
    map[name] = existing.isEmpty
        ? await db.insert('work_zones', payload)
        : (existing.first['id'] as int);
    if (existing.isNotEmpty) {
      await db.update('work_zones', payload, where: 'id=?', whereArgs: [map[name]]);
    }
  }
  return map;
}

Future<Map<String, int>> _mergeCrews(
  Database db,
  List<Map<String, dynamic>> rows,
  Map<String, int> zoneIds,
) async {
  final map = <String, int>{};
  for (final c in rows) {
    final name = (c['name'] ?? '').toString().trim();
    if (name.isEmpty) continue;
    final existing = await db.query('crews', where: 'name=?', whereArgs: [name]);
    final payload = {
      'name': name,
      'supervisor_document': (c['supervisor_document'] ?? '').toString(),
      'driver_document': c['driver_document'],
      'zone_id': zoneIds[(c['zone_name'] ?? '').toString()],
      'valid_from': (c['valid_from'] ?? '2026-01-01').toString(),
      'valid_until': (c['valid_until'] ?? '2027-12-31').toString(),
    };
    map[name] = existing.isEmpty
        ? await db.insert('crews', payload)
        : (existing.first['id'] as int);
    if (existing.isNotEmpty) {
      await db.update('crews', payload, where: 'id=?', whereArgs: [map[name]]);
    }
  }
  return map;
}

Future<void> _mergeTemplates(Database db, List<Map<String, dynamic>> rows) async {
  for (final t in rows) {
    final name = (t['name'] ?? '').toString().trim();
    if (name.isEmpty) continue;
    final existing = await db.query('shift_templates', where: 'name=?', whereArgs: [name]);
    if (existing.isEmpty) {
      await db.insert('shift_templates', t);
    } else {
      await db.update('shift_templates', t, where: 'id=?', whereArgs: [existing.first['id']]);
    }
  }
}

Future<void> _mergeWorkers(
  Database db,
  List<Map<String, dynamic>> rows,
  Map<String, int> crewIds,
) async {
  for (final w in rows) {
    final doc = (w['document'] ?? '').toString().trim();
    if (doc.isEmpty) continue;
    final existing = await db.query('workers', where: 'document=?', whereArgs: [doc]);
    final payload = {
      'name': (w['name'] ?? '').toString(),
      'document': doc,
      'job': (w['job'] ?? 'Operario').toString(),
      'crew_id': crewIds[(w['crew_name'] ?? '').toString()],
      'schedule_json': w['schedule_json'],
      'authorization_reference': w['authorization_reference'],
      'authorization_policy': w['authorization_policy'],
      'authorization_at': w['authorization_at'],
    };
    if (existing.isEmpty) {
      await db.insert('workers', payload);
    } else {
      await db.update('workers', payload, where: 'document=?', whereArgs: [doc]);
    }
  }
}
