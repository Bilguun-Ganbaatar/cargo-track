import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class AppDatabase {
  static Database? _database;
  static Future<Database> get database async => _database ??= await _open();
  static Future<Database> _open() async => openDatabase(
    p.join(await getDatabasesPath(), 'cargo_track.db'),
    version: 1,
    onConfigure: (db) async {
      await db.execute('PRAGMA foreign_keys = ON');
    },
    onCreate: (db, version) async {
      await db.execute(
        "CREATE TABLE accounts (uid TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL UNIQUE, role TEXT NOT NULL CHECK(role IN ('customer','admin')))",
      );
      await db.execute(
        'CREATE TABLE cargos (id TEXT PRIMARY KEY, owner_id TEXT NOT NULL REFERENCES accounts(uid), track_code TEXT NOT NULL UNIQUE, description TEXT NOT NULL, status INTEGER NOT NULL DEFAULT 0 CHECK(status BETWEEN 0 AND 4), weight REAL CHECK(weight > 0 AND weight <= 1000), price INTEGER CHECK(price >= 3000), created_at TEXT NOT NULL)',
      );
      await db.execute(
        'CREATE TABLE cargo_history (id INTEGER PRIMARY KEY AUTOINCREMENT, cargo_id TEXT NOT NULL REFERENCES cargos(id) ON DELETE CASCADE, status INTEGER NOT NULL CHECK(status BETWEEN 0 AND 4), changed_at TEXT NOT NULL, UNIQUE(cargo_id,status))',
      );
      await db.execute('CREATE INDEX cargo_owner_idx ON cargos(owner_id)');
    },
  );
}
