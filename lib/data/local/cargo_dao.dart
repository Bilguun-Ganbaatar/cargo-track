import 'package:sqflite/sqflite.dart';

import '../../core/cargo_rules.dart';
import '../../core/validators.dart';
import '../../models/account.dart';
import '../../models/cargo.dart';
import '../../models/cargo_history.dart';

/// Local operations only. Supply actorUid from the authenticated session.
class CargoDao {
  CargoDao(this.db);
  final Database db;

  Future<Account> _actor(Transaction txn, String uid) async {
    final rows = await txn.query(
      'accounts',
      where: 'uid = ?',
      whereArgs: [uid],
    );
    if (rows.isEmpty) throw StateError('Бүртгэл олдсонгүй');
    return Account.fromMap(rows.single);
  }

  Future<void> _record(
    Transaction txn,
    String id,
    CargoStatus status,
    DateTime at,
  ) async {
    await txn.insert(
      'cargo_history',
      CargoHistory(cargoId: id, status: status, changedAt: at).toMap(),
    );
  }

  Future<void> add(String actorUid, Cargo cargo) => db.transaction((txn) async {
    final user = await _actor(txn, actorUid);
    if (!CargoRules.canEdit(
          user.isAdmin,
          user.uid == cargo.ownerId,
          cargo.status,
        ) ||
        cargo.weight != null ||
        cargo.price != null) {
      throw StateError('Ачаа бүртгэх эрх эсвэл төлөв буруу');
    }
    if (Validators.trackCode(cargo.trackCode) != null ||
        Validators.requiredText(cargo.description) != null) {
      throw ArgumentError('Трак код эсвэл тайлбар буруу');
    }
    await txn.insert('cargos', cargo.toMap());
    await _record(txn, cargo.id, cargo.status, cargo.createdAt);
  });

  Future<Cargo> _forAdmin(Transaction txn, String uid, String id) async {
    if (!(await _actor(txn, uid)).isAdmin) {
      throw StateError('Админы эрх шаардлагатай');
    }
    final rows = await txn.query('cargos', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) throw StateError('Ачаа олдсонгүй');
    return Cargo.fromMap(rows.single);
  }

  Future<void> weigh(String actorUid, String id, double kg) =>
      db.transaction((txn) async {
        final cargo = await _forAdmin(txn, actorUid, id);
        if (cargo.status != CargoStatus.warehouse) {
          throw StateError('Зөвхөн агуулахад жинлэнэ');
        }
        await txn.update(
          'cargos',
          {'weight': kg, 'price': CargoRules.price(kg)},
          where: 'id = ?',
          whereArgs: [id],
        );
      });

  Future<void> advance(String actorUid, String id, CargoStatus next) =>
      db.transaction((txn) async {
        final cargo = await _forAdmin(txn, actorUid, id);
        if (!CargoRules.canAdvance(cargo.status, next, cargo.weight)) {
          throw StateError('Төлөвийн дараалал болон жинг шалгана уу');
        }
        await txn.update(
          'cargos',
          {'status': next.index},
          where: 'id = ?',
          whereArgs: [id],
        );
        await _record(txn, id, next, DateTime.now().toUtc());
      });
}
