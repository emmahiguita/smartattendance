// ============================================================================
// ARCHIVO: local_database_service.dart
// QUÉ HACE: Fachada singleton/Riverpod de la base de datos SQLite offline.
// PARA QUÉ SIRVE: Centraliza la apertura segura de `smartattendance_offline.db`
//                 y expone las operaciones de usuarios y sincronización.
// CÓMO FUNCIONA: Inicializa SQLite bajo demanda en `_initDB()` delegando DDL
//                a `local_database_schema.dart` y CRUD a mixins especializados.
// POR QUÉ: Cumple Clean Architecture, SRP y límite < 199 líneas físicas.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../logging/app_logger.dart';
import 'local_database_schema.dart';
import 'local_database_sync_ops.dart';
import 'local_database_user_ops.dart';

/// Servicio principal de almacenamiento local SQLite con soporte offline.
class LocalDatabaseService extends LocalDatabaseBase
    with LocalDatabaseUserOps, LocalDatabaseSyncOps {
  Database? _db;

  /// Instancia abierta de la base de datos SQLite.
  @override
  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'smartattendance_offline.db');

    return openDatabase(
      path,
      version: 8,
      onCreate: (db, _) async {
        await createLocalDatabaseTables(db);
        AppLogger.info('SQLite tables created');
      },
      onUpgrade: upgradeLocalDatabase,
      onOpen: createLocalDatabaseV3Tables,
    );
  }
}

/// Proveedor Riverpod del servicio SQLite local.
final localDatabaseServiceProvider = Provider<LocalDatabaseService>((ref) {
  return LocalDatabaseService();
});
