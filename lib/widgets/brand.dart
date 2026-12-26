import 'package:material_ui/material_ui.dart';

import '../core/cargo_rules.dart';

const ink = Color(0xff122943),
    orange = Color(0xffffad52),
    muted = Color(0xff50667b);
String money(int n) =>
    '${n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} ₮';
String date(DateTime dt) {
  final d = dt.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year}.${two(d.month)}.${two(d.day)}  ${two(d.hour)}:${two(d.minute)}';
}

class Mark extends StatelessWidget {
  const Mark({super.key});
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.view_in_ar_rounded, color: orange, size: 32),
      SizedBox(width: 9),
      Text(
        'CargoTrack',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 22,
          letterSpacing: -.6,
        ),
      ),
    ],
  );
}

class Journey extends StatelessWidget {
  const Journey(this.stage, {super.key});
  final CargoStatus stage;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final status in CargoStatus.values) ...[
        if (status.index > 0)
          Expanded(
            child: Container(
              height: 3,
              color: status.index <= stage.index
                  ? orange
                  : const Color(0xffdce3eb),
            ),
          ),
        CircleAvatar(
          radius: 11,
          backgroundColor: status.index <= stage.index
              ? ink
              : const Color(0xffdce3eb),
          child: Icon(
            status.index < stage.index ? Icons.check : Icons.circle,
            size: status == stage ? 10 : 7,
            color: status == stage ? orange : Colors.white,
          ),
        ),
      ],
    ],
  );
}

class Problem extends StatelessWidget {
  const Problem(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
