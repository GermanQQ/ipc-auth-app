import 'package:material_ui/material_ui.dart';

/// Кнопка-команда «$ label» з прямими кутами.
class TerminalButton extends StatelessWidget {
  const TerminalButton({
    super.key,
    required this.label,
    required this.color,
    required this.onPressed,
    this.filled = false,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    const shape = RoundedRectangleBorder(borderRadius: BorderRadius.zero);
    final text = Text('\$ $label', style: const TextStyle(fontWeight: FontWeight.w700));
    return filled
        ? FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.black, shape: shape),
            onPressed: onPressed,
            child: text,
          )
        : OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color), shape: shape),
            onPressed: onPressed,
            child: text,
          );
  }
}
