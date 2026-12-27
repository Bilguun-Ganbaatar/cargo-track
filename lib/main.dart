import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'app.dart';
import 'data/local/app_database.dart';
import 'data/repository.dart';

const demo = bool.fromEnvironment('DEMO');
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: CircularProgressIndicator())),
    ),
  );
  try {
    const project = String.fromEnvironment('PROJECT_ID');
    if (demo && !kDebugMode) throw StateError('Demo requires debug');
    if (!demo && project.isEmpty) {
      throw StateError(
        'bash cargo.sh demo эсвэл bash cargo.sh run ажиллуулна уу',
      );
    }
    final app = await Firebase.initializeApp(
      options: demo
          ? const FirebaseOptions(
              apiKey: 'ADemoProjectApiKey000000000000000000000',
              appId: '1:1:android:1',
              messagingSenderId: '1',
              projectId: 'demo-cargotrack',
            )
          : const FirebaseOptions(
              apiKey: String.fromEnvironment('API_KEY'),
              appId: String.fromEnvironment('APP_ID'),
              messagingSenderId: String.fromEnvironment('SENDER_ID'),
              projectId: project,
            ),
    );
    final auth = FirebaseAuth.instanceFor(app: app);
    final store = FirebaseFirestore.instanceFor(app: app);
    if (demo) {
      await auth.useAuthEmulator('10.0.2.2', 9198);
      store.useFirestoreEmulator('10.0.2.2', 8188);
      store.settings = store.settings.copyWith(persistenceEnabled: false);
      await restoreDemoSession(auth);
    }
    final db = await AppDatabase.open(
      databaseFactory,
      p.join(await getDatabasesPath(), 'mirror_${app.options.projectId}.db'),
    );
    runApp(CargoApp(accounts: Accounts(auth, store), database: db, demo: demo));
  } catch (e) {
    final detail = e is FirebaseException
        ? '${e.plugin}/${e.code}'
        : e.runtimeType.toString();
    debugPrint('CargoTrack startup: $detail');
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                e is StateError
                    ? e.message
                    : 'Firebase эсвэл SQLite тохиргоог шалгана уу. $detail',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Local Auth Emulator users disappear when the demo server stops.
// Only the demo entry point calls this recovery path.
Future<void> restoreDemoSession(FirebaseAuth auth) async {
  final user = auth.currentUser;
  if (user == null) return;
  try {
    await user.reload().timeout(const Duration(seconds: 10));
    return;
  } on FirebaseAuthException catch (e) {
    debugPrint('CargoTrack demo reload: ${e.code}');
  } on TimeoutException {
    debugPrint('CargoTrack demo reload: timeout');
  }
  await auth.signOut();
}
