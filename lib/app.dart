import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'data/repository.dart';
import 'providers/state.dart';
import 'screens/auth.dart';
import 'screens/home.dart';
import 'widgets/brand.dart';
import 'models/account.dart';

String? guard(bool loading, Account? user, String path) {
  final target = loading
      ? '/start'
      : user == null
      ? '/login'
      : user.isAdmin
      ? '/admin'
      : '/customer';
  return path == target ? null : target;
}

class CargoApp extends StatefulWidget {
  const CargoApp({
    super.key,
    required this.accounts,
    required this.database,
    this.demo = false,
  });
  final Accounts accounts;
  final Database database;
  final bool demo;
  @override
  State<CargoApp> createState() => _CargoAppState();
}

class _CargoAppState extends State<CargoApp> {
  late final session = Session(widget.accounts)..restore();
  late final router = GoRouter(
    initialLocation: '/start',
    refreshListenable: session,
    redirect: (_, state) =>
        guard(session.loading, session.user, state.uri.path),
    routes: [
      GoRoute(
        path: '/start',
        builder: (_, _) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: '/login', builder: (_, _) => const SignIn()),
      GoRoute(
        path: '/admin',
        builder: (_, _) {
          final user = session.user;
          if (user == null || !user.isAdmin) return const SizedBox.shrink();
          return ChangeNotifierProvider(
            key: ValueKey(user.uid),
            create: (_) => CargoList(
              Shipments(widget.accounts.store, widget.database, user),
            ),
            child: const AdminHome(),
          );
        },
      ),
      GoRoute(
        path: '/customer',
        builder: (_, _) {
          final user = session.user;
          if (user == null || user.isAdmin) return const SizedBox.shrink();
          return ChangeNotifierProvider(
            key: ValueKey(user.uid),
            create: (_) => CargoList(
              Shipments(widget.accounts.store, widget.database, user),
            ),
            child: const CustomerHome(),
          );
        },
      ),
    ],
  );
  @override
  void dispose() {
    router.dispose();
    session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: session,
    child: MaterialApp.router(
      title: 'CargoTrack',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      builder: (_, child) => widget.demo
          ? Banner(
              message: 'DEMO',
              location: BannerLocation.topStart,
              color: const Color(0xffbf5719),
              child: child,
            )
          : child!,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xfff2f5f9),
        colorScheme: ColorScheme.fromSeed(
          seedColor: ink,
          primary: ink,
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: ink,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xfff3f6fa),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: orange,
            foregroundColor: ink,
            minimumSize: const Size(48, 52),
            textStyle: const TextStyle(
              fontFamily: "Roboto",
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
    ),
  );
}
