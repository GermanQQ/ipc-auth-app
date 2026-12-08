import 'package:material_ui/material_ui.dart';

import 'app.dart';

/// AUTH — «сервер» у сценарії single sign-on.
///
/// Застосунок, у якому користувач логіниться один раз. Він тримає сесію і роздає її іншим
/// застосункам компанії (Shop): відповідає на запити, видає токен, повідомляє про logout.
/// Так у реальному світі працюють Microsoft Authenticator (брокер для Outlook і Teams)
/// і Google Play Services.
void main() => runApp(const AuthApp());
