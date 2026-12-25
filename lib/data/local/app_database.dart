import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class AppDatabase {
  static Future<Database>? _opening;
  static Future<Database> get database => _opening ??= _open();
  static Future<Database> _open() async {
    try {
      return await open(
        databaseFactory,
        p.join(await getDatabasesPath(), 'cargo_track.db'),
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  static Future<Database> open(DatabaseFactory factory, String path) =>
      factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 2,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) async {
            await db.execute("""
          CREATE TABLE accounts (
            uid TEXT PRIMARY KEY NOT NULL, name TEXT NOT NULL,
            phone TEXT NOT NULL UNIQUE,
            role TEXT NOT NULL CHECK(role IN ('customer','admin'))
          )
        """);
            await _tables(db);
          },
          onUpgrade: (db, oldVersion, newVersion) async {
            if (oldVersion < 2) {
              // Invalid or conflicting v1 data causes rollback, never a silent deletion.
              await db.execute(
                'ALTER TABLE cargo_history RENAME TO old_history',
              );
              await db.execute('ALTER TABLE cargos RENAME TO old_cargos');
              await db.execute('DROP INDEX IF EXISTS cargo_owner_idx');
              await _tables(db);
              await db.execute(
                '''INSERT INTO cargos(id,owner_id,track_code,description,status,weight,price,created_at)
            SELECT id,owner_id,upper(trim(track_code)),description,status,weight,price,created_at FROM old_cargos''',
              );
              await db.execute(
                '''INSERT INTO cargo_history(id,cargo_id,status,changed_at)
            SELECT id,cargo_id,status,changed_at FROM old_history''',
              );
              await db.execute('DROP TABLE old_history');
              await db.execute('DROP TABLE old_cargos');
            }
          },
        ),
      );

  static Future<void> _tables(Database db) async {
    await db.execute('''
      CREATE TABLE cargos (
        id TEXT PRIMARY KEY NOT NULL,
        owner_id TEXT NOT NULL REFERENCES accounts(uid),
        track_code TEXT NOT NULL UNIQUE CHECK(
          length(track_code) BETWEEN 8 AND 20 AND track_code NOT GLOB '*[^A-Z0-9]*'),
        description TEXT NOT NULL CHECK(length(trim(description)) > 0),
        status INTEGER NOT NULL DEFAULT 0 CHECK(status IN (0,1,2,3,4)),
        weight REAL CHECK(weight > 0 AND weight <= 1000),
        price INTEGER CHECK(price >= 3000),
        created_at TEXT NOT NULL,
        CHECK((weight IS NULL) = (price IS NULL)),
        CHECK(status != 0 OR weight IS NULL),
        CHECK(status < 2 OR weight IS NOT NULL)
      )
    ''');
    await db.execute('''
      CREATE TABLE cargo_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cargo_id TEXT NOT NULL REFERENCES cargos(id) ON DELETE CASCADE,
        status INTEGER NOT NULL CHECK(status IN (0,1,2,3,4)),
        changed_at TEXT NOT NULL, UNIQUE(cargo_id,status)
      )
    ''');
    await db.execute('CREATE INDEX cargo_owner_idx ON cargos(owner_id)');
  }
}
