import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Що Auth відкриває іншим застосункам.
///
/// Android: компоненти з маніфесту (exported + signature permission).
/// iOS: спільні сховища, куди Auth кладе сесію.
class ExposedComponentsPanel extends StatelessWidget {
  const ExposedComponentsPanel._({required this.title, required this.rows});

  factory ExposedComponentsPanel.android() => const ExposedComponentsPanel._(
        title: 'EXPORTED COMPONENTS',
        rows: [
          ('receiver ', 'IpcBroadcastReceiver', 'LOGOUT → вийти всюди', AuthColors.amber),
          ('service  ', 'MessengerService', 'хто залогінений?', AuthColors.cyan),
          ('service  ', 'AidlService', 'getToken() + push', AuthColors.green),
        ],
      );

  factory ExposedComponentsPanel.ios() => const ExposedComponentsPanel._(
        title: 'SHARED STORAGE',
        rows: [
          ('keychain ', 'TEAMID.com.ipcdemo.shared', 'token', AuthColors.cyan),
          ('app group', 'group.com.ipcdemo.shared', 'account', AuthColors.amber),
          ('darwin   ', 'com.ipcdemo.session.changed', 'сигнал «змінилось»', AuthColors.green),
        ],
      );

  final String title;

  /// (тип, назва, призначення, колір)
  final List<(String, String, String, Color)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AuthColors.panel, border: Border.all(color: AuthColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('[ $title ]', style: const TextStyle(color: AuthColors.dim, fontSize: 12, letterSpacing: 1.5)),
          const SizedBox(height: 8),
          for (final (kind, name, purpose, color) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '$kind  ', style: const TextStyle(color: AuthColors.dim, fontSize: 12)),
                TextSpan(text: name, style: TextStyle(color: color, fontSize: 12)),
                TextSpan(
                  text: '\n${' ' * (kind.length + 2)}# $purpose',
                  style: const TextStyle(color: AuthColors.dim, fontSize: 11),
                ),
              ])),
            ),
        ],
      ),
    );
  }
}
