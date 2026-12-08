import 'package:ipc_bridge/ipc_bridge.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Журнал IPC як `tail -f ipc.log`: кожен тип запису має свій колір.
class TerminalLog extends StatelessWidget {
  const TerminalLog({super.key, required this.log});

  final IpcLog log;

  static Color _color(IpcLogKind kind) => switch (kind) {
        IpcLogKind.outgoing => Colors.white60,
        IpcLogKind.incoming => AuthColors.green,
        IpcLogKind.state => AuthColors.cyan,
        IpcLogKind.error => AuthColors.red,
      };

  static String _prefix(IpcLogKind kind) => switch (kind) {
        IpcLogKind.outgoing => '✔',
        IpcLogKind.incoming => '⬅',
        IpcLogKind.state => '●',
        IpcLogKind.error => '✖',
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: const Color(0xFF1A2420),
            child: Text(
              '${authName.toLowerCase()}@ipc:~\$ tail -f ipc.log',
              style: const TextStyle(color: AuthColors.dim, fontSize: 12),
            ),
          ),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: log,
              builder: (context, entries, _) => entries.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('waiting for connections…▍', style: TextStyle(color: AuthColors.dim, fontSize: 12)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                      itemCount: entries.length,
                      itemBuilder: (_, i) {
                        final e = entries[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '${e.clock}  ${_prefix(e.kind)} ${e.text}',
                            style: TextStyle(color: _color(e.kind), fontSize: 11.5, height: 1.3),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
