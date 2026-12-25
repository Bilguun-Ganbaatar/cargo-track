import 'package:material_ui/material_ui.dart';

import 'core/cargo_rules.dart';

void main() => runApp(const CargoApp());

class CargoApp extends StatelessWidget {
  const CargoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CargoTrack',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF152B48)),
      scaffoldBackgroundColor: const Color(0xFFF5F7FA),
    ),
    home: const WelcomeScreen(),
  );
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('CargoTrack')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(
          Icons.local_shipping_outlined,
          size: 90,
          color: Color(0xFF152B48),
        ),
        const SizedBox(height: 24),
        Text(
          'Ачаагаа хялбар хянаарай',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 24),
        Card(
          child: ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: const Text('Карго тариф'),
            subtitle: const Text('Доод үнэ ${CargoRules.minimum} ₮'),
            trailing: Text('${CargoRules.tariff} ₮/кг'),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Ачааны төлөв',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        for (final status in CargoStatus.values)
          ListTile(
            leading: CircleAvatar(child: Text('${status.index + 1}')),
            title: Text(status.label),
          ),
      ],
    ),
  );
}
