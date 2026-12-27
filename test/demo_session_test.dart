import 'package:cargo_track/main.dart' show restoreDemoSession;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class _DemoUser extends Fake implements User {
  _DemoUser(this.problem);
  final Exception? problem;
  @override
  Future<void> reload() async {
    if (problem != null) throw problem!;
  }
}

class _DemoAuth extends Fake implements FirebaseAuth {
  _DemoAuth(this.currentUser);
  @override
  User? currentUser;
  int exits = 0;
  @override
  Future<void> signOut() async {
    currentUser = null;
    exits++;
  }
}

void main() {
  test('Fresh demo opens login without any sign-out', () async {
    final auth = _DemoAuth(null);
    await restoreDemoSession(auth);
    expect(auth.exits, 0);
  });
  test('Valid demo session survives an app restart', () async {
    final auth = _DemoAuth(_DemoUser(null));
    await restoreDemoSession(auth);
    expect(auth.exits, 0);
    expect(auth.currentUser, isNotNull);
  });
  test('Unexpected Auth reload code returns demo to login', () async {
    final auth = _DemoAuth(_DemoUser(FirebaseAuthException(code: 'unknown')));
    await restoreDemoSession(auth);
    expect(auth.exits, 1);
    expect(auth.currentUser, isNull);
  });
}
