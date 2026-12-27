part of 'home.dart';

class AdminHome extends StatelessWidget {
  const AdminHome({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<CargoList>();
    final items = state.visible;
    return Scaffold(
      appBar: header(context),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Админ самбар',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                IconButton(
                  onPressed: state.reload,
                  tooltip: 'Шинэчлэх',
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('search'),
              decoration: const InputDecoration(
                fillColor: Colors.white,
                hintText: 'Трак код эсвэл утас',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: state.search,
            ),
            const SizedBox(height: 14),
            if (state.loading)
              const LinearProgressIndicator()
            else if (state.error != null) ...[
              Problem(state.error!),
              TextButton(
                onPressed: state.reload,
                child: const Text('Дахин оролдох'),
              ),
            ] else ...[
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final stage in [null, ...CargoStatus.values])
                    ChoiceChip(
                      key: Key('stage-${stage?.index}'),
                      showCheckmark: false,
                      label: Text(
                        '${stage?.label ?? "Бүгд"}  ${state.count(stage)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: state.stage == stage ? Colors.white : ink,
                        ),
                      ),
                      selectedColor: ink,
                      backgroundColor: Colors.white,
                      selected: state.stage == stage,
                      onSelected: (v) => state.filter(v ? stage : null),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(30),
                  child: Center(
                    child: Text(
                      state.boxes.isEmpty
                          ? 'Ачаа бүртгэгдээгүй байна'
                          : 'Тохирох ачаа олдсонгүй',
                    ),
                  ),
                )
              else ...[
                Text(
                  'АЧАА   ·   ${items.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: muted,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                for (final box in items)
                  Card(
                    color: Colors.white,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        showModalBottomSheet<void>(
                          context: context,
                          useSafeArea: true,
                          isScrollControlled: true,
                          showDragHandle: true,
                          builder: (_) => ChangeNotifierProvider.value(
                            value: state,
                            child: ProcessSheet(box.id),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    box.trackCode,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            Text(
                              '${box.ownerName}  ·  ${box.phone}',
                              style: const TextStyle(color: muted),
                            ),
                            const SizedBox(height: 14),
                            Journey(box.status),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 14,
                              children: [
                                Text(box.status.label),
                                if (box.weight != null)
                                  Text(
                                    '${box.weight} кг  ·  ${money(box.price!)}',
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class ProcessSheet extends StatefulWidget {
  const ProcessSheet(this.id, {super.key});
  final String id;
  @override
  State<ProcessSheet> createState() => _ProcessSheetState();
}

class _ProcessSheetState extends State<ProcessSheet> {
  String raw = '';
  bool busy = false;
  String? error;
  Future<void> apply(Future<void> Function() action) async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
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
    final state = context.watch<CargoList>();
    final box = state.boxes.where((b) => b.id == widget.id).firstOrNull;
    if (box == null) {
      return const SafeArea(child: ListTile(title: Text('Ачаа олдсонгүй')));
    }
    final kg = double.tryParse(raw.trim().replaceAll(',', '.'));
    final valid = kg != null && CargoRules.validWeight(kg);
    final next = box.status == CargoStatus.delivered
        ? null
        : CargoStatus.values[box.status.index + 1];
    final warehouse = box.status == CargoStatus.warehouse;
    final ready =
        next != null &&
        CargoRules.canAdvance(box.status, next, box.weight) &&
        (!warehouse || raw.isEmpty);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          0,
          22,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              box.trackCode,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(
              '${box.ownerName}  ·  ${box.phone}',
              style: const TextStyle(color: muted),
            ),
            const SizedBox(height: 12),
            Text(box.description),
            const SizedBox(height: 16),
            Journey(box.status),
            const SizedBox(height: 10),
            Text(
              box.status.label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (box.price != null)
              Text('${box.weight} кг   ·   ${money(box.price!)}'),
            const SizedBox(height: 16),
            if (warehouse) ...[
              TextField(
                key: const Key('kg'),
                enabled: !busy,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: box.weight == null ? 'Ачааны жин' : 'Жинг засах',
                  suffixText: 'кг',
                  hintText: '2.5',
                  errorText: raw.isNotEmpty && !valid
                      ? '0-ээс их, 1000 кг хүртэл оруулна уу'
                      : null,
                ),
                onChanged: (s) => setState(() {
                  raw = s;
                  error = null;
                }),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: ink,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Тариф ${money(CargoRules.tariff)}/кг  ·  Доод үнэ ${money(CargoRules.minimum)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      valid ? money(CargoRules.price(kg)) : '—',
                      style: const TextStyle(
                        color: orange,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('weigh'),
                onPressed: !busy && valid
                    ? () => apply(() => state.repo.weigh(box, kg))
                    : null,
                child: const Text('Жин хадгалах'),
              ),
              if (box.weight == null)
                const Center(
                  child: Text(
                    'Жин хадгалсны дараа тээвэрт гаргана.',
                    style: TextStyle(color: muted),
                  ),
                ),
            ],
            if (error != null) Problem(error!),
            if (next != null && (!warehouse || box.weight != null))
              FilledButton.icon(
                key: const Key('advance'),
                icon: const Icon(Icons.arrow_forward),
                onPressed: !busy && ready
                    ? () async {
                        if (next == CargoStatus.delivered) {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Text('Ачааг олгох уу?'),
                              content: Text(
                                '${box.trackCode} · ${box.ownerName}\nЭнэ үйлдлийг буцаах боломжгүй.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(c, false),
                                  child: const Text('Болих'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(c, true),
                                  child: const Text('Олгох'),
                                ),
                              ],
                            ),
                          );
                          if (!mounted || ok != true) return;
                        }
                        await apply(() => state.repo.advance(box));
                      }
                    : null,
                label: Text(
                  next == CargoStatus.delivered ? 'Ачаа олгох' : next.label,
                ),
              ),
            if (busy) const LinearProgressIndicator(),
            const Divider(height: 26),
            for (final s in CargoStatus.values.where(
              (s) => box.entered(s) != null,
            ))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  children: [
                    Text(s.label),
                    Text(
                      date(box.entered(s)!),
                      style: const TextStyle(color: muted),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
