import 'package:cargo_track/data/repository.dart';
import 'package:cargo_track/models/account.dart';
import 'package:cargo_track/models/cargo.dart';
import 'package:cargo_track/core/cargo_rules.dart';
import 'package:cargo_track/providers/state.dart';
import 'package:cargo_track/screens/home.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class Sample extends Fake implements Shipments {
  @override
  Account get user => const Account(
    uid: 'x',
    name: 'Билгүүн',
    phone: '88000001',
    role: AccountRole.customer,
  );
  @override
  Stream<List<Cargo>> watch() => Stream.value([
    for (final s in [
      CargoStatus.registered,
      CargoStatus.warehouse,
      CargoStatus.delivered,
    ])
      Cargo(
        id: 'id${s.index}',
        ownerId: 'x',
        trackCode: 'CN12345${s.index}',
        description: 'Ном',
        createdAt: DateTime.utc(2026),
        status: s,
        price: s.index == 0 ? null : 6750,
        weight: s.index == 0 ? null : 2.5,
      ),
  ]);
}

void main() {
  testWidgets(
    'Customer total, details, delete confirmation and form validation',
    (t) async {
      t.view.physicalSize = const Size(375, 812);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => CargoList(Sample()),
          child: const MaterialApp(home: CustomerHome()),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('6,750 ₮'), findsWidgets);
      expect(
        t.element(find.byType(CustomerHome)).read<CargoList>().total,
        6750,
      );
      await t.tap(find.text('CN123450'));
      await t.pumpAndSettle();
      await t.tap(find.text('Устгах'));
      await t.pumpAndSettle();
      expect(find.text('Ачааг устгах уу?'), findsOneWidget);
      await t.tap(find.text('Болих'));
      await t.pumpAndSettle();
      await t.tap(find.text('Засах'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('track')), '12');
      await t.tap(find.text('Хадгалах'));
      await t.pumpAndSettle();
      expect(find.textContaining('8–20'), findsOneWidget);
    },
  );
}
