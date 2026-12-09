import 'package:material_ui/material_ui.dart';

import 'app.dart';

/// Auth — сервер single sign-on: тримає сесію і роздає її іншим застосункам компанії через IPC.
void main() => runApp(const AuthApp());
