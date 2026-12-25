import '../core/cargo_rules.dart';

class CargoHistory {
  final String cargoId;
  final CargoStatus status;
  final DateTime changedAt;
  const CargoHistory({
    required this.cargoId,
    required this.status,
    required this.changedAt,
  });
  Map<String, dynamic> toMap() => {
    'cargo_id': cargoId,
    'status': status.index,
    'changed_at': changedAt.toUtc().toIso8601String(),
  };
  factory CargoHistory.fromMap(Map<String, dynamic> map) => CargoHistory(
    cargoId: map['cargo_id'] as String,
    status: CargoStatus.values[map['status'] as int],
    changedAt: DateTime.parse(map['changed_at'] as String),
  );
}
