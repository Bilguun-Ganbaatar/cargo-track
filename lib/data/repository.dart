import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sqflite/sqflite.dart' show Database;

import '../core/cargo_rules.dart';
import '../core/validators.dart';
import '../models/account.dart';
import '../models/cargo.dart';

class Notice implements Exception {
  final String text;
  const Notice(this.text);
}

String readable(Object e) {
  if (e is Notice) return e.text;
  if (e is FirebaseException) {
    return switch (e.code) {
      'email-already-in-use' => 'Утасны дугаар бүртгэлтэй байна',
      'wrong-password' ||
      'invalid-credential' ||
      'user-not-found' ||
      'invalid-login-credentials' => 'Утас эсвэл нууц үг буруу байна',
      'too-many-requests' => 'Түр хүлээгээд дахин оролдоно уу',
      'permission-denied' =>
        'Эрх хүрэхгүй байна. Бүртгэл болон Firestore дүрмээ шалгана уу.',
      'weak-password' => 'Илүү хүчтэй нууц үг сонгоно уу',
      'operation-not-allowed' =>
        'Firebase-д Email/Password нэвтрэлтийг идэвхжүүлнэ үү',
      _ => 'Холболтоо шалгана уу (${e.code})',
    };
  }
  return 'Үйлдэл амжилтгүй. Холболтоо шалгаад дахин оролдоно уу.';
}

class Accounts {
  Accounts(this.auth, this.store);
  final FirebaseAuth auth;
  final FirebaseFirestore store;
  String _alias(String phone) => '${phone.trim()}@cargo.example.com';
  Future<Account?> restore() async {
    final user = auth.currentUser;
    if (user == null) return null;
    return _profile(user);
  }

  Future<Account> login(String phone, String password) async {
    final result = await auth.signInWithEmailAndPassword(
      email: _alias(phone),
      password: password,
    );
    return _profile(result.user!);
  }

  Future<Account> register(String name, String phone, String password) async {
    final result = await auth.createUserWithEmailAndPassword(
      email: _alias(phone),
      password: password,
    );
    final user = result.user!;
    await user.updateDisplayName(name.trim());
    return _profile(user, name: name.trim());
  }

  Future<Account> _profile(User user, {String? name}) async {
    final doc = store.collection('accounts').doc(user.uid);
    final data =
        (await doc
                .get(const GetOptions(source: Source.server))
                .timeout(const Duration(seconds: 15)))
            .data();
    if (data != null) return Account.fromMap({...data, 'uid': user.uid});
    // Recover a registration interrupted between Auth and Firestore.
    final phone = user.email?.split('@').first ?? '';
    if (Validators.phone(phone) != null) {
      throw const Notice('Бүртгэл буруу байна');
    }
    final account = Account(
      uid: user.uid,
      name: name ?? user.displayName ?? 'Хэрэглэгч',
      phone: phone,
      role: AccountRole.customer,
    );
    await doc.set(account.toMap()..remove('uid'));
    return account;
  }

  Future<void> logout() => auth.signOut();
}

class Shipments {
  Shipments(this.store, this.db, this.user);
  final FirebaseFirestore store;
  final Database db;
  final Account user;
  CollectionReference<Map<String, dynamic>> get _boxes =>
      store.collection('cargos');
  CollectionReference<Map<String, dynamic>> get _keys =>
      store.collection('tracks');

  Stream<List<Cargo>> watch() {
    if (user.isAdmin) throw const Notice('Хэрэглэгчийн эрх шаардлагатай');
    return _boxes
        .where('owner', isEqualTo: user.uid)
        .snapshots(includeMetadataChanges: true)
        .where((s) => !s.metadata.hasPendingWrites)
        .asyncMap((s) async {
          if (!s.metadata.isFromCache) {
            final boxes = s.docs.map((d) {
              final m = d.data();
              return Cargo(
                id: d.id,
                ownerId: user.uid,
                trackCode: m['code'],
                description: m['description'],
                status: CargoStatus.values[m['status'] as int],
                createdAt: (m['created'] as Timestamp).toDate(),
                weight: (m['weight'] as num?)?.toDouble(),
                price: m['price'] as int?,
              );
            }).toList();
            await db.transaction((tx) async {
              // This file is a single-session mirror. Never mix accounts on logout.
              await tx.delete('cargos');
              await tx.delete('accounts');
              await tx.insert('accounts', user.toMap());
              for (final box in boxes) {
                await tx.insert('cargos', box.toMap());
                await tx.insert('cargo_history', {
                  'cargo_id': box.id,
                  'status': 0,
                  'changed_at': box.createdAt.toUtc().toIso8601String(),
                });
              }
            });
          }
          final rows = await db.query(
            'cargos',
            where: 'owner_id = ?',
            whereArgs: [user.uid],
            orderBy: 'created_at DESC',
          );
          return rows.map(Cargo.fromMap).toList();
        });
  }

  Future<void> save(String raw, String text, {Cargo? previous}) async {
    final code = Validators.normalizeTrack(raw);
    final desc = text.trim();
    if (Validators.trackCode(code) != null ||
        desc.isEmpty ||
        desc.length > 300) {
      throw const Notice('Код болон тайлбараа шалгана уу');
    }
    if (user.isAdmin) throw const Notice('Хэрэглэгчийн эрх шаардлагатай');
    final ref = _boxes.doc(previous?.id);
    await store.runTransaction((tx) async {
      if (previous != null) await _editable(tx, previous);
      if (previous?.trackCode != code) {
        final key = _keys.doc(code);
        if ((await tx.get(key)).exists) {
          throw const Notice('Энэ трак код бүртгэлтэй байна');
        }
        tx.set(key, {'id': ref.id});
        if (previous != null) tx.delete(_keys.doc(previous.trackCode));
      }
      if (previous == null) {
        tx.set(ref, {
          'owner': user.uid,
          'code': code,
          'description': desc,
          'status': 0,
          'created': FieldValue.serverTimestamp(),
        });
      } else {
        tx.update(ref, {'code': code, 'description': desc});
      }
    });
  }

  Future<void> _editable(Transaction tx, Cargo old) async {
    final data = (await tx.get(_boxes.doc(old.id))).data();
    if (data == null ||
        data['code'] != old.trackCode ||
        data['description'] != old.description) {
      throw const Notice('Ачааны мэдээлэл өөрчлөгдсөн байна. Дахин нээнэ үү.');
    }
    if (!CargoRules.canEdit(
      user.isAdmin,
      data['owner'] == user.uid,
      CargoStatus.values[data['status'] as int],
    )) {
      throw const Notice('Энэ ачааг өөрчлөх боломжгүй');
    }
  }

  Future<void> remove(Cargo old) => store.runTransaction<void>((tx) async {
    await _editable(tx, old);
    tx.delete(_keys.doc(old.trackCode));
    tx.delete(_boxes.doc(old.id));
  });
}
