import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Шапка «AUTH_SERVER · ONLINE · pid».
class ServerHeader extends StatelessWidget {
  const ServerHeader({super.key, required this.pid});

  final int? pid;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AuthColors.border))),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined, color: AuthColors.green, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${authName.toUpperCase()}_SERVER',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 2),
                ),
                const Text('тримає сесію, роздає її іншим', style: TextStyle(fontSize: 11, color: AuthColors.dim)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Row(children: [
                _PulseDot(),
                SizedBox(width: 6),
                Text('ONLINE', style: TextStyle(color: AuthColors.green, fontSize: 12, fontWeight: FontWeight.w700)),
              ]),
              Text('pid ${pid ?? '…'}', style: const TextStyle(color: AuthColors.dim, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Пульсуюча зелена точка «сервер працює».
class _PulseDot extends StatefulWidget {
  const _PulseDot();

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.25, end: 1.0).animate(_controller),
        child: Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: AuthColors.green,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: AuthColors.green, blurRadius: 8)],
          ),
        ),
      );
}
