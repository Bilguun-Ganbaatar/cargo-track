import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/repository.dart';
import '../core/cargo_rules.dart';
import '../models/account.dart';
import '../models/cargo.dart';

class Session extends ChangeNotifier {
  Session(this.repo);
  final Accounts repo;
  Account? user;
  String? error;
  bool loading = true, busy = false;
  Future<void> restore() => perform(repo.restore);
  Future<void> perform(Future<Account?> Function() action) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      user = await action();
    } catch (e) {
      error = readable(e);
    } finally {
      loading = false;
      busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() => perform(() async {
    await repo.logout();
    return null;
  });
}

class CargoList extends ChangeNotifier {
  CargoList(this.repo) {
    reload();
  }
  final Shipments repo;
  List<Cargo> boxes = [];
  String? error;
  bool loading = true;
  StreamSubscription<List<Cargo>>? _sub;
  int get total => boxes
      .where((c) => c.status != CargoStatus.delivered)
      .fold(0, (n, c) => n + (c.price ?? 0));
  void reload() {
    _sub?.cancel();
    loading = true;
    error = null;
    notifyListeners();
    _sub = repo.watch().listen(
      (data) {
        boxes = data;
        error = null;
        loading = false;
        notifyListeners();
      },
      onError: (Object e) {
        error = readable(e);
        loading = false;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
