import 'package:cargo_track/core/cargo_rules.dart';
import 'package:cargo_track/data/local/app_database.dart';
import 'package:cargo_track/data/local/cargo_dao.dart';
import 'package:cargo_track/models/cargo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'dart:io';

void main() {
  sqfliteFfiInit();
  late Database db;
  late CargoDao dao;
  Cargo box(String id, String track) => Cargo(
    id: id,
    ownerId: 'a',
    trackCode: track,
    description: 'Ном',
    createdAt: DateTime.utc(2026),
  );
  Future<Map<String, Object?>> row() async => (await db.query('cargos')).single;
  setUp(() async {
    db = await AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath);
    dao = CargoDao(db);
    await db.execute(
      "INSERT INTO accounts VALUES ('a','A','99112233','customer'), ('b','B','88112233','admin'), ('c','C','66112233','customer')",
    );
    await dao.add('a', box('1', ' cn123456 '));
  });
  tearDown(() => db.close());
  test('Tracking number stored uppercase and unique', () async {
    expect((await row())['track_code'], 'CN123456');
    await expectLater(
      dao.add('a', box('2', 'CN123456')),
      throwsA(isA<DatabaseException>()),
    );
    expect(await db.query('cargo_history'), hasLength(1));
  });
  test('Reject direct SQL with no weight for transit', () async {
    await expectLater(
      db.update('cargos', {'status': 2}),
      throwsA(isA<DatabaseException>()),
    );
  });
  test('Only owner registers, only admin advances and weighs', () async {
    for (final uid in ['c', 'b']) {
      await expectLater(dao.add(uid, box('2', 'AA112233')), throwsStateError);
    }
    await expectLater(
      dao.advance('a', '1', CargoStatus.warehouse),
      throwsStateError,
    );
    await expectLater(dao.weigh('b', '1', 2), throwsStateError);
    await dao.advance('b', '1', CargoStatus.warehouse);
    await expectLater(dao.weigh('a', '1', 2), throwsStateError);
  });
  test('Delivery requires warehouse weight and records five stages', () async {
    await dao.advance('b', '1', CargoStatus.warehouse);
    await expectLater(
      dao.advance('b', '1', CargoStatus.transit),
      throwsStateError,
    );
    await dao.weigh('b', '1', 2.5);
    expect((await row())['price'], 6750);
    for (final status in CargoStatus.values.skip(2)) {
      await dao.advance('b', '1', status);
    }
    expect(
      (await db.query('cargo_history', orderBy: 'id')).map((r) => r['status']),
      [0, 1, 2, 3, 4],
    );
    await expectLater(
      dao.advance('b', '1', CargoStatus.arrived),
      throwsStateError,
    );
  });
  test('History failure rolls back status', () async {
    await db.execute(
      "CREATE TRIGGER fail BEFORE INSERT ON cargo_history BEGIN SELECT RAISE(ABORT,'test'); END",
    );
    await expectLater(
      dao.advance('b', '1', CargoStatus.warehouse),
      throwsA(isA<DatabaseException>()),
    );
    expect((await row())['status'], 0);
  });
  test('v1 upgrade preserves cargo and history on reopen', () async {
    final folder = await Directory.systemTemp.createTemp('cargo-test-');
    addTearDown(() async {
      await folder.delete(recursive: true);
    });
    final path = '${folder.path}/v1.db';
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (d, v) async {
          await d.execute(
            'CREATE TABLE accounts(uid TEXT PRIMARY KEY, name TEXT, phone TEXT, role TEXT)',
          );
          await d.execute(
            'CREATE TABLE cargos(id TEXT PRIMARY KEY, owner_id TEXT REFERENCES accounts(uid),track_code TEXT,description TEXT,status INTEGER,weight REAL,price INTEGER,created_at TEXT)',
          );
          await d.execute(
            'CREATE TABLE cargo_history(id INTEGER PRIMARY KEY,cargo_id TEXT REFERENCES cargos(id) ON DELETE CASCADE,status INTEGER,changed_at TEXT)',
          );
          await d.execute(
            "INSERT INTO accounts VALUES('a','A','99112233','customer')",
          );
          await d.insert(
            'cargos',
            box('1', 'CN123456').toMap()..['track_code'] = 'cn123456',
          );
          await d.execute(
            "INSERT INTO cargo_history VALUES(1,'1',0,'2026-01-01')",
          );
        },
      ),
    );
    await old.close();
    final newer = await AppDatabase.open(databaseFactoryFfi, path);
    addTearDown(newer.close);
    expect((await newer.query('cargos')).single['track_code'], 'CN123456');
    expect(await newer.query('cargo_history'), hasLength(1));
    expect(await newer.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });
}
