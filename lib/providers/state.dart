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
  String query = '';
  CargoStatus? stage;
  int count(CargoStatus? s) =>
      s == null ? boxes.length : boxes.where((c) => c.status == s).length;
  List<Cargo> get visible => boxes
      .where(
        (c) =>
            (stage == null || c.status == stage) &&
            (c.trackCode.contains(query) || c.phone.contains(query)),
      )
      .toList();
  void search(String value) {
    query = value.trim().toUpperCase();
    notifyListeners();
  }

  void filter(CargoStatus? value) {
    stage = value;
    notifyListeners();
  }

  Timer? _watchdog;
  void reload() {
    _watchdog?.cancel();
    _watchdog = Timer(const Duration(seconds: 20), () {
      if (!loading) return;
      error = 'Сервер хариу өгсөнгүй. Холболтоо шалгана уу.';
      loading = false;
      notifyListeners();
    });
    _sub?.cancel();
    loading = true;
    error = null;
    notifyListeners();
    _sub = repo.watch().listen(
      (data) {
        _watchdog?.cancel();
        boxes = data;
        error = null;
        loading = false;
        notifyListeners();
      },
      onError: (Object e) {
        _watchdog?.cancel();
        error = readable(e);
        loading = false;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
