import 'package:cargo_track/data/repository.dart';
import 'package:cargo_track/data/local/app_database.dart';
import 'package:cargo_track/models/account.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  const user = Account(
    uid: 'a',
    name: 'A',
    phone: '88000001',
    role: AccountRole.customer,
  );
  test('Register as customer and sign out', () async {
    final auth = MockFirebaseAuth(
      mockUser: MockUser(uid: 'abc', email: '88000001@cargo.example.com'),
    );
    final accounts = Accounts(auth, FakeFirebaseFirestore());
    final me = await accounts.register('Билгүүн', '88000001', 'Example!09');
    expect(me.isAdmin, false);
    expect(me.name, 'Билгүүн');
    await accounts.logout();
    expect(await accounts.restore(), isNull);
  });
  test(
    'Save, scope, duplicate, change code, delete and SQLite history',
    () async {
      final db = await AppDatabase.open(
        databaseFactoryFfi,
        inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final store = FakeFirebaseFirestore();
      final repo = Shipments(store, db, user);
      await store.collection('cargos').add({'owner': 'different'});
      await repo.save(' cn123456 ', 'Хувцас');
      final box = (await repo.watch().first).single;
      expect(box.trackCode, 'CN123456');
      expect(await db.query('cargo_history'), hasLength(1));
      await expectLater(
        repo.save('cn123456', 'Өөр бараа'),
        throwsA(isA<Notice>()),
      );
      await repo.save('CN123457', 'Ном', previous: box);
      final updated = (await repo.watch().first).single;
      expect(updated.description, 'Ном');
      expect(updated.id, box.id);
      expect((await store.doc('tracks/CN123456').get()).exists, false);
      await expectLater(repo.remove(box), throwsA(isA<Notice>()));
      await repo.remove(updated);
      expect(await repo.watch().first, isEmpty);
      expect(await db.query('cargo_history'), isEmpty);
    },
  );
}
