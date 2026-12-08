import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Панель консолі: «[ TAG ]», опис, значення в чорному блоці, довільний віджет і кнопки.
class TerminalPanel extends StatelessWidget {
  const TerminalPanel({
    super.key,
    required this.tag,
    required this.color,
    required this.body,
    this.value,
    this.extra,
    this.actions = const [],
  });

  final String tag;
  final Color color;
  final String body;
  final String? value;
  final Widget? extra;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: AuthColors.panel, border: Border(left: BorderSide(color: color, width: 3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '[ $tag ]',
            style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 1.5),
          ),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
          if (value != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              color: Colors.black,
              child: Text(value!, style: TextStyle(color: color, fontSize: 13, height: 1.4)),
            ),
          ],
          if (extra != null) ...[const SizedBox(height: 8), extra!],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ],
      ),
    );
  }
}
