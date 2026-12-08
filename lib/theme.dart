import 'package:material_ui/material_ui.dart';

/// Назва застосунку в текстах. Змінюється в одному місці.
const authName = 'Auth';

/// Демо-акаунти, між якими можна перемикатися.
const demoAccounts = ['olena@company.demo', 'taras@company.demo'];

/// Темна «серверна консоль», навмисно протилежна до світлого Shop.
abstract final class AuthColors {
  static const background = Color(0xFF0A0E0D);
  static const panel = Color(0xFF111816);
  static const border = Color(0xFF1E2A26);
  static const green = Color(0xFF39FF88);
  static const amber = Color(0xFFFFB547);
  static const cyan = Color(0xFF4DD0E1);
  static const red = Color(0xFFFF5C5C);
  static const dim = Color(0xFF6B7F78);
}
