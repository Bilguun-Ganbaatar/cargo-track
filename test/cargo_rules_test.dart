import 'package:flutter_test/flutter_test.dart';
import 'package:cargo_track/core/cargo_rules.dart';
import 'package:cargo_track/core/validators.dart';

void main() {
  test('Normal price', () => expect(CargoRules.price(2.5), 6750));
  test('Minimum price', () => expect(CargoRules.price(0.5), 3000));
  test('Rounded price', () => expect(CargoRules.price(1.234), 3332));
  test(
    'Invalid weight',
    () => expect(() => CargoRules.price(0), throwsArgumentError),
  );
  test('Maximum weight', () => expect(CargoRules.validWeight(1001), false));
  test(
    'Cannot skip',
    () => expect(
      CargoRules.canAdvance(CargoStatus.registered, CargoStatus.transit, 2),
      false,
    ),
  );
  test(
    'Transit requires weight',
    () => expect(
      CargoRules.canAdvance(CargoStatus.warehouse, CargoStatus.transit, null),
      false,
    ),
  );
  test(
    'Valid transition',
    () => expect(
      CargoRules.canAdvance(CargoStatus.warehouse, CargoStatus.transit, 2),
      true,
    ),
  );
  test('Tracking validator', () {
    expect(Validators.trackCode('CN123456'), null);
    expect(Validators.trackCode('ABC'), isNotNull);
  });
  test('Phone validator', () {
    expect(Validators.phone('99112233'), null);
    expect(Validators.phone('12345678'), isNotNull);
  });
  test('Password validator', () {
    expect(Validators.password('123'), isNotNull);
    expect(Validators.password('123456'), null);
  });
  test(
    'Only owner edits',
    () =>
        expect(CargoRules.canEdit(false, false, CargoStatus.registered), false),
  );
  test(
    'Only admin weighs',
    () => expect(CargoRules.canWeigh(false, CargoStatus.warehouse), false),
  );
}
