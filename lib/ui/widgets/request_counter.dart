import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Великий лічильник запитів від інших застосунків: видно, що Auth обслуговує чужі процеси.
class RequestCounter extends StatelessWidget {
  const RequestCounter({super.key, required this.count, required this.lastVia});

  final int count;
  final String? lastVia;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AuthColors.panel,
        border: Border.all(color: AuthColors.green.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '> ЗАПИТИ ВІД ІНШИХ ЗАСТОСУНКІВ',
                  style: TextStyle(color: AuthColors.dim, fontSize: 11, letterSpacing: 1.2),
                ),
                const SizedBox(height: 4),
                Text('last: ${lastVia ?? '—'}', style: const TextStyle(color: AuthColors.green, fontSize: 12)),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
            child: Text(
              count.toString().padLeft(3, '0'),
              key: ValueKey(count),
              style: const TextStyle(
                fontSize: 44,
                color: AuthColors.green,
                fontWeight: FontWeight.w700,
                shadows: [Shadow(color: AuthColors.green, blurRadius: 18)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
