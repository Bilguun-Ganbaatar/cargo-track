import 'package:cargo_track/core/cargo_rules.dart';
import 'package:cargo_track/data/local/app_database.dart';
import 'package:cargo_track/data/repository.dart';
import 'package:cargo_track/models/account.dart';
import 'package:cargo_track/models/cargo.dart';
import 'package:cargo_track/providers/state.dart';
import 'package:cargo_track/screens/home.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const client = Account(
  uid: 'a',
  name: 'Билгүүн',
  phone: '88000001',
  role: AccountRole.customer,
);
const admin = Account(
  uid: 'b',
  name: 'Админ',
  phone: '99000001',
  role: AccountRole.admin,
);

class Fixtures extends Fake implements Shipments {
  Fixtures({this.user = admin});
  @override
  final Account user;
  @override
  Stream<List<Cargo>> watch() => Stream.value([
    for (final i in [1, 3, 0, 4])
      Cargo(
        id: 'p$i',
        ownerId: 'a',
        ownerName: 'Билгүүн',
        phone: client.phone,
        trackCode: 'CN8032410$i',
        description: ['Пүүз', 'Ноосон цамц', '', 'Ном', 'Чихэвч'][i],
        createdAt: DateTime(2026, 12, 19, 10, 35),
        status: CargoStatus.values[i],
        history: {
          for (final st in CargoStatus.values.take(i + 1))
            st: DateTime(2026, 12, 19 + st.index, 10 + st.index, 35),
        },
        weight: i > 1 ? 2.5 : null,
        price: i > 1 ? 6750 : null,
      ),
  ]);
}

void main() {
  sqfliteFfiInit();
  late Shipments staff, customer;
  late Database db;
  Future<Cargo> current() async => (await staff.watch().first).single;
  group('Cargo workflow', () {
    setUp(() async {
      db = await AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath);
      final store = FakeFirebaseFirestore();
      await store.doc('accounts/a').set(client.toMap()..remove('uid'));
      customer = Shipments(store, db, client);
      staff = Shipments(store, db, admin);
      await customer.save('CN000010', 'Shoes');
    });
    tearDown(() async => db.close());
    test('Warehouse, payment and delivery keep five dates', () async {
      final first = await current();
      expect(first.phone, client.phone);
      expect(first.ownerName, client.name);
      await staff.advance(first);
      final warehouse = await current();
      await staff.weigh(warehouse, 2.5);
      final weighed = await current();
      expect(weighed.price, 6750);
      await staff.advance(weighed);
      await staff.advance(await current());
      await staff.advance(await current());
      final done = (await customer.watch().first).single;
      expect(done.status, CargoStatus.delivered);
      expect(done.history.keys, containsAll(CargoStatus.values));
      expect(
        await db.query(
          'cargo_history',
          where: 'cargo_id = ?',
          whereArgs: [done.id],
        ),
        hasLength(5),
      );
      await expectLater(staff.advance(done), throwsA(isA<Notice>()));
    });
    test('Customer cannot process, admin cannot add', () async {
      final item = await current();
      await expectLater(customer.advance(item), throwsA(isA<Notice>()));
      await expectLater(staff.save('CN123456', 'Test'), throwsA(isA<Notice>()));
      await expectLater(staff.weigh(item, 1), throwsA(isA<Notice>()));
      await staff.advance(item);
      final received = await current();
      await expectLater(customer.remove(received), throwsA(isA<Notice>()));
      await expectLater(
        customer.save('CN123456', 'Edit', previous: received),
        throwsA(isA<Notice>()),
      );
      await expectLater(customer.weigh(received, 1), throwsA(isA<Notice>()));
    });
    test(
      'No stale advance, no invalid weights, no unweighed transit',
      () async {
        final item = await current();
        await staff.advance(item);
        await expectLater(staff.advance(item), throwsA(isA<Notice>()));
        final received = await current();
        await expectLater(staff.advance(received), throwsA(isA<Notice>()));
        for (final kg in [0.0, -1.0, 1000.01, double.nan]) {
          await expectLater(staff.weigh(received, kg), throwsA(isA<Notice>()));
        }
        await staff.weigh(received, 0.5);
        expect((await current()).price, 3000);
        await expectLater(staff.weigh(received, 2), throwsA(isA<Notice>()));
        await staff.weigh(await current(), 1.234);
        expect((await current()).price, 3332);
      },
    );
  });
  testWidgets('Admin filters and previews a fee', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CargoList(Fixtures()),
        child: const MaterialApp(home: AdminHome()),
      ),
    );
    await t.pumpAndSettle();
    final search = find.byKey(const Key('search'));
    await t.enterText(search, 'cn80324101');
    await t.pumpAndSettle();
    expect(find.text('CN80324101'), findsOneWidget);
    expect(find.text('CN80324103'), findsNothing);
    await t.enterText(search, '88000001');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('stage-1')));
    await t.pumpAndSettle();
    expect(find.text('CN80324103'), findsNothing);
    await t.tap(find.text('CN80324101'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('advance')), findsNothing);
    await t.enterText(find.byKey(const Key('kg')), '2,5');
    await t.pumpAndSettle();
    expect(find.text('6,750 ₮'), findsOneWidget);
  });

  testWidgets('Completed shipment shows five dates without edit controls', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CargoList(Fixtures(user: client)),
        child: const MaterialApp(home: CustomerHome()),
      ),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('CN80324104'), 220);
    await t.ensureVisible(find.text('CN80324104'));
    await t.pumpAndSettle();
    await t.tap(find.text('CN80324104'));
    await t.pumpAndSettle();
    expect(find.textContaining('2026.12.'), findsNWidgets(5));
    expect(find.text('Засах'), findsNothing);
    expect(find.text('Устгах'), findsNothing);
  });
  testWidgets('Admin can cancel final handover', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CargoList(Fixtures()),
        child: const MaterialApp(home: AdminHome()),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('CN80324103'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ачаа олгох'));
    await t.pumpAndSettle();
    expect(find.text('Ачааг олгох уу?'), findsOneWidget);
    await t.tap(find.text('Болих'));
    await t.pumpAndSettle();
    expect(find.byType(ProcessSheet), findsOneWidget);
  });
}
