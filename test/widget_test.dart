import 'package:flutter_test/flutter_test.dart';
import 'package:cargo_track/main.dart';

void main() {
  testWidgets('Cargo welcome screen', (tester) async {
    await tester.pumpWidget(const CargoApp());
    expect(find.text('CargoTrack'), findsOneWidget);
    expect(find.text('2700 ₮/кг'), findsOneWidget);
    expect(find.text('Бүртгүүлсэн'), findsOneWidget);
  });
}
