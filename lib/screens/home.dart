import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/cargo_rules.dart';
import '../core/validators.dart';
import '../data/repository.dart';
import '../models/cargo.dart';
import '../providers/state.dart';
import '../widgets/brand.dart';

AppBar header(BuildContext context) => AppBar(
  title: const Mark(),
  actions: [
    IconButton(
      tooltip: 'Гарах',
      icon: const Icon(Icons.logout_rounded),
      onPressed: () async {
        final s = context.read<Session>();
        await s.logout();
        if (context.mounted && s.error != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.error!)));
        }
      },
    ),
  ],
);

class AdminHome extends StatelessWidget {
  const AdminHome({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: header(context),
    body: ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text('Админ самбар', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        StreamBuilder(
          stream: context
              .read<Session>()
              .repo
              .store
              .collection('cargos')
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) return Problem(readable(s.error!));
            if (!s.hasData) return const LinearProgressIndicator();
            final docs = s.data!.docs;
            return Column(
              children: [
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.warehouse_outlined),
                    title: const Text('Нийт ачаа'),
                    trailing: Text('${docs.length}'),
                  ),
                ),
                for (final st in CargoStatus.values)
                  ListTile(
                    title: Text(st.label),
                    trailing: Text(
                      '${docs.where((d) => d.data()['status'] == st.index).length}',
                    ),
                  ),
                if (docs.isEmpty) const Text('Ачаа бүртгэгдээгүй байна'),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class CustomerHome extends StatelessWidget {
  const CustomerHome({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<CargoList>();
    final me = state.repo.user;
    return Scaffold(
      appBar: header(context),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: orange,
        foregroundColor: ink,
        icon: const Icon(Icons.add),
        label: const Text('Ачаа нэмэх'),
        onPressed: () => openSheet(context, state.repo),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          state.reload();
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 112),
          itemCount: state.loading || state.error != null || state.boxes.isEmpty
              ? 2
              : state.boxes.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Сайн уу, ${me.name}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: ink,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Олгогдоогүй ачааны нийт төлбөр',
                          style: TextStyle(color: Colors.white70),
                        ),
                        Text(
                          state.loading || state.error != null
                              ? '—'
                              : money(state.total),
                          style: const TextStyle(
                            fontSize: 32,
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Divider(color: Colors.white24, height: 30),
                        Text(
                          '${CargoRules.tariff} ₮/кг   ·   Доод үнэ ${money(CargoRules.minimum)}',
                          style: const TextStyle(color: orange),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Миний ачаа',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              );
            }
            if (state.loading) return const LinearProgressIndicator();
            if (state.error != null) {
              return Column(
                children: [
                  Problem(state.error!),
                  TextButton(
                    onPressed: state.reload,
                    child: const Text('Дахин оролдох'),
                  ),
                ],
              );
            }
            if (state.boxes.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(top: 30),
                child: Column(
                  children: [
                    Icon(Icons.inventory_2_outlined, size: 60, color: muted),
                    SizedBox(height: 16),
                    Text(
                      'Ачаа бүртгэгдээгүй байна',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Трак кодоо оруулж эхний ачаагаа нэмээрэй.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted),
                    ),
                  ],
                ),
              );
            }
            final box = state.boxes[i - 1];
            return Card(
              color: Colors.white,
              elevation: 0,
              clipBehavior: Clip.antiAlias,
              margin: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () => openSheet(context, state.repo, box),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              box.trackCode,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                letterSpacing: .4,
                              ),
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      Text(
                        box.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted),
                      ),
                      const SizedBox(height: 16),
                      Journey(box.status),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 18,
                        runSpacing: 6,
                        children: [
                          Text(box.status.label),
                          Text(
                            box.price == null
                                ? 'Үнэ хүлээгдэж байна'
                                : money(box.price!),
                            style: const TextStyle(color: muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

void openSheet(BuildContext context, Shipments repo, [Cargo? box]) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => CargoSheet(repo, box),
  );
}

class CargoSheet extends StatefulWidget {
  const CargoSheet(this.repo, this.box, {super.key});
  final Shipments repo;
  final Cargo? box;
  @override
  State<CargoSheet> createState() => _CargoSheetState();
}

class _CargoSheetState extends State<CargoSheet> {
  final form = GlobalKey<FormState>();
  late final code = TextEditingController(text: widget.box?.trackCode);
  late final desc = TextEditingController(text: widget.box?.description);
  late bool editing = widget.box == null;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    code.dispose();
    desc.dispose();
    super.dispose();
  }

  Future<void> save({bool remove = false}) async {
    if (busy) return;
    if (!remove && !form.currentState!.validate()) return;
    if (remove) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Ачааг устгах уу?'),
          content: Text(widget.box!.trackCode),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Болих'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Устгах'),
            ),
          ],
        ),
      );
      if (!mounted || ok != true) return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (remove) {
        await widget.repo.remove(widget.box!);
      } else {
        await widget.repo.save(code.text, desc.text, previous: widget.box);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = readable(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final box = widget.box;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        22,
        0,
        22,
        MediaQuery.viewInsetsOf(context).bottom + 32,
      ),
      child: SafeArea(
        top: false,
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                editing
                    ? (box == null ? 'Шинэ ачаа' : 'Ачаа засах')
                    : box!.trackCode,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 18),
              if (error != null) Problem(error!),
              if (editing) ...[
                TextFormField(
                  key: const Key('track'),
                  controller: code,
                  validator: Validators.trackCode,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Трак код',
                    hintText: 'CN12345678',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('desc'),
                  controller: desc,
                  validator: Validators.requiredText,
                  maxLength: 300,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Барааны тайлбар',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: busy ? null : () => save(),
                  child: Text(busy ? 'Хадгалж байна…' : 'Хадгалах'),
                ),
              ] else if (box != null) ...[
                Text(box.description),
                const SizedBox(height: 16),
                Text(
                  'Жин   ${box.weight == null ? '—' : '${box.weight} кг'}      Үнэ   ${box.price == null ? '—' : money(box.price!)}',
                ),
                const SizedBox(height: 20),
                Journey(box.status),
                for (final st in CargoStatus.values)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(
                      st.index <= box.status.index
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                      color: st.index <= box.status.index ? ink : Colors.grey,
                    ),
                    title: Text(st.label),
                    subtitle: st.index == 0 ? Text(date(box.createdAt)) : null,
                  ),
                if (box.status == CargoStatus.registered) ...[
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => editing = true),
                    child: const Text('Засах'),
                  ),
                  TextButton(
                    onPressed: busy ? null : () => save(remove: true),
                    child: const Text(
                      'Устгах',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
