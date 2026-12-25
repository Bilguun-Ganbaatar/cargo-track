enum CargoStatus { registered, warehouse, transit, arrived, delivered }

extension CargoStatusLabel on CargoStatus {
  String get label => [
    'Бүртгүүлсэн',
    'Агуулахад ирсэн',
    'Тээвэрлэж байна',
    'УБ-д ирсэн',
    'Олгосон',
  ][index];
}

class CargoRules {
  static const studentCode = '22B1NUM6552';
  static const minimum = 3000;
  static final tariff =
      2500 + 100 * int.parse(studentCode.substring(studentCode.length - 1));
  static bool validWeight(double kg) => kg.isFinite && kg > 0 && kg <= 1000;
  static int price(double kg) {
    if (!validWeight(kg)) throw ArgumentError('Жин буруу байна');
    final amount = (kg * tariff).round();
    return amount < minimum ? minimum : amount;
  }

  static bool canAdvance(CargoStatus from, CargoStatus to, double? weight) =>
      to.index == from.index + 1 &&
      (to != CargoStatus.transit || (weight != null && validWeight(weight)));
  static bool canEdit(bool isAdmin, bool isOwner, CargoStatus status) =>
      !isAdmin && isOwner && status == CargoStatus.registered;
  static bool canWeigh(bool isAdmin, CargoStatus status) =>
      isAdmin && status == CargoStatus.warehouse;
}
