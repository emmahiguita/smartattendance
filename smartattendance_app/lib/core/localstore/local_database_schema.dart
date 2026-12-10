// ============================================================================
// ARCHIVO: local_database_schema.dart
// QUÉ HACE: Define el esquema SQLite inicial, las migraciones incrementales
//           (v2-v8) y la siembra segura del Super Administrador local.
// PARA QUÉ SIRVE: Aísla la definición DDL de las operaciones CRUD diarias.
// CÓMO FUNCIONA: Expone funciones puras invocadas por `LocalDatabaseService`
//                durante `onCreate`, `onUpgrade` y `onOpen`.
// POR QUÉ: Aplica SRP y mantiene `local_database_service.dart` < 199 líneas.
// ============================================================================

import 'package:sqflite/sqflite.dart';

/// Crea todas las tablas base de la versión actual de la base offline.
Future<void> createLocalDatabaseTables(Database db) async {
  await db.execute('''
    CREATE TABLE offline_attendances (
      uuid_marca TEXT PRIMARY KEY,
      usuario_id INTEGER NOT NULL,
      fecha_hora_local TEXT NOT NULL,
      tipo TEXT,
      latitud REAL,
      longitud REAL,
      direccion TEXT,
      foto_path TEXT,
      sincronizado INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE usuarios_locales (
      id INTEGER PRIMARY KEY,
      cedula TEXT NOT NULL UNIQUE,
      nombre TEXT NOT NULL,
      apellido TEXT NOT NULL,
      correo TEXT,
      cargo TEXT,
      foto_url TEXT,
      telefono TEXT,
      fecha_nacimiento TEXT,
      direccion TEXT,
      is_admin INTEGER NOT NULL DEFAULT 0,
      password_hash TEXT
    )
  ''');
  await createLocalDatabaseV3Tables(db);
}

/// Ejecuta migraciones incrementales según la versión previa almacenada.
Future<void> upgradeLocalDatabase(
  Database db,
  int oldVersion,
  int newVersion,
) async {
  if (oldVersion < 2) {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS usuarios_locales (
        id INTEGER PRIMARY KEY,
        cedula TEXT NOT NULL UNIQUE,
        nombre TEXT NOT NULL,
        apellido TEXT NOT NULL,
        correo TEXT,
        cargo TEXT,
        foto_url TEXT,
        telefono TEXT,
        is_admin INTEGER NOT NULL DEFAULT 0,
        password_hash TEXT
      )
    ''');
  }
  if (oldVersion < 4) await createLocalDatabaseV3Tables(db);
  if (oldVersion < 5) await _addColumnSafe(db, 'usuarios_locales', 'fecha_nacimiento TEXT');
  if (oldVersion < 5) await _addColumnSafe(db, 'usuarios_locales', 'direccion TEXT');
  if (oldVersion < 6) await _addColumnSafe(db, 'offline_messages', 'recipient_cedula TEXT');
  if (oldVersion < 7) {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS offline_profiles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        changes TEXT NOT NULL,
        sincronizado INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
  }
  if (oldVersion < 8) await _addColumnSafe(db, 'offline_attendances', 'foto_path TEXT');
}

/// Crea tablas introducidas desde v3 (caché empleados, historial, QR, mensajes).
Future<void> createLocalDatabaseV3Tables(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS empleados_cache (
      id INTEGER PRIMARY KEY,
      cedula TEXT NOT NULL UNIQUE,
      nombre TEXT NOT NULL,
      apellido TEXT NOT NULL,
      correo TEXT,
      cargo TEXT,
      foto_url TEXT,
      telefono TEXT,
      is_admin INTEGER NOT NULL DEFAULT 0,
      updated_at TEXT NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE IF NOT EXISTS attendance_history (
      id INTEGER PRIMARY KEY,
      usuario_id INTEGER NOT NULL,
      tipo TEXT NOT NULL,
      fecha TEXT NOT NULL,
      hora TEXT NOT NULL,
      latitud REAL,
      longitud REAL,
      direccion TEXT,
      nombre TEXT,
      apellido TEXT,
      cedula TEXT,
      cargo TEXT,
      created_at TEXT NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE IF NOT EXISTS local_qr_codes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      usuario_id INTEGER NOT NULL,
      codigo TEXT NOT NULL,
      usado INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE IF NOT EXISTS offline_profiles (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      changes TEXT NOT NULL,
      sincronizado INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE IF NOT EXISTS offline_messages (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      recipient_id INTEGER NOT NULL,
      recipient_cedula TEXT,
      body TEXT NOT NULL,
      sincronizado INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    )
  ''');
  await _seedSuperAdmin(db);
}

Future<void> _addColumnSafe(Database db, String table, String columnDef) async {
  try {
    await db.execute('ALTER TABLE $table ADD COLUMN $columnDef');
  } catch (_) {/* La columna ya existe */}
}

Future<void> _seedSuperAdmin(Database db) async {
  try {
    final existing = await db.query(
      'usuarios_locales',
      where: 'cedula = ?',
      whereArgs: ['1007331963'],
    );
    if (existing.isNotEmpty) return;
    await db.insert('usuarios_locales', {
      'id': 1,
      'cedula': '1007331963',
      'nombre': 'Emmanuel',
      'apellido': 'Higuita',
      'correo': 'emmanuel.higuita@gmail.com',
      'cargo': 'Administrador',
      'telefono': '3000000000',
      'is_admin': 1,
      'password_hash':
          'pbkdf2-sha256\$10000\$xIeUasVJdsGstkwliWo4gQ==\$nnpzLMRKRrcawJVgOSviiQkJbBNcwfj8KfTVsrAHe8Y=',
    });
  } catch (_) {}
}
