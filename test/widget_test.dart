import 'package:cargo_track/app.dart';
import 'package:cargo_track/data/repository.dart';
import 'package:cargo_track/models/account.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class StubDatabase extends Fake implements Database {}

void main() {
  const user = Account(
    uid: 'a',
    name: 'A',
    phone: '88000001',
    role: AccountRole.customer,
  );
  const admin = Account(
    uid: 'b',
    name: 'B',
    phone: '99000001',
    role: AccountRole.admin,
  );
  test('Router enforces role on direct links', () {
    expect(guard(false, null, '/admin'), '/login');
    expect(guard(false, user, '/admin'), '/customer');
    expect(guard(false, admin, '/customer'), '/admin');
    expect(guard(false, admin, '/admin'), isNull);
    expect(guard(true, null, '/customer'), '/start');
  });
  testWidgets('Sign-in validates before sending and switches to registration', (
    t,
  ) async {
    await t.pumpWidget(
      CargoApp(
        accounts: Accounts(MockFirebaseAuth(), FakeFirebaseFirestore()),
        database: StubDatabase(),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('CargoTrack'), findsOneWidget);
    await t.tap(find.byKey(const Key('submit')));
    await t.pumpAndSettle();
    expect(find.text('Утасны дугаар буруу байна'), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('switch')));
    await t.tap(find.byKey(const Key('switch')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('name')), findsOneWidget);
  });
  testWidgets('Restored admin can logout', (t) async {
    final store = FakeFirebaseFirestore();
    await store
        .collection('accounts')
        .doc('b')
        .set(admin.toMap()..remove('uid'));
    await t.pumpWidget(
      CargoApp(
        accounts: Accounts(
          MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'b')),
          store,
        ),
        database: StubDatabase(),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Админ самбар'), findsOneWidget);
    await t.tap(find.byTooltip('Гарах'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('phone')), findsOneWidget);
  });
}
