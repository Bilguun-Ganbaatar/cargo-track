import '../core/validators.dart';
import '../core/cargo_rules.dart';

class Cargo {
  final String id, ownerId, trackCode, description;
  final CargoStatus status;
  final double? weight;
  final int? price;
  final DateTime createdAt;
  const Cargo({
    required this.id,
    required this.ownerId,
    required this.trackCode,
    required this.description,
    required this.createdAt,
    this.status = CargoStatus.registered,
    this.weight,
    this.price,
  });
  Map<String, dynamic> toMap() => {
    'id': id,
    'owner_id': ownerId,
    'track_code': Validators.normalizeTrack(trackCode),
    'description': description,
    'status': status.index,
    'weight': weight,
    'price': price,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
  factory Cargo.fromMap(Map<String, dynamic> map) => Cargo(
    id: map['id'] as String,
    ownerId: map['owner_id'] as String,
    trackCode: map['track_code'] as String,
    description: map['description'] as String,
    status: CargoStatus.values[map['status'] as int],
    weight: (map['weight'] as num?)?.toDouble(),
    price: map['price'] as int?,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}
