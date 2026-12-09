import 'package:flutter_test/flutter_test.dart';
import 'package:ipc_auth/app.dart';

/// Текст кнопок екрана Auth, щоб не повторювати рядки в кожному тесті.
const loginButton = r'$ login';
const logoutButton = r'$ logout';

/// Допоміжні дії для тестів Auth: дочекатися елемента, натиснути з паузою, стартувати без сесії.
extension Waiting on WidgetTester {
  /// Малює кадри, доки [done] не поверне true, інакше падає після [timeout].
  /// Потрібен замість pumpAndSettle: на екрані Auth нескінченна анімація (пульсуюча точка),
  /// тому pumpAndSettle ніколи не дочекається кінця анімацій і падає з таймаутом.
  Future<void> pumpUntil(bool Function() done, {Duration timeout = const Duration(seconds: 10)}) async {
    final deadline = DateTime.now().add(timeout);
    while (!done()) {
      if (DateTime.now().isAfter(deadline)) throw TestFailure('Не дочекалися за ${timeout.inSeconds} с');
      await pump(const Duration(milliseconds: 100));
    }
  }

  /// Чекає, доки [finder] знайде віджет на екрані.
  Future<void> pumpUntilFound(Finder finder) => pumpUntil(() => finder.evaluate().isNotEmpty);

  /// Натискає і дає 300 мс на перебудову екрана після натискання.
  Future<void> tapAndWait(Finder finder) async {
    await tap(finder);
    await pump(const Duration(milliseconds: 300));
  }

  /// Запускає Auth і виходить, якщо хтось залогінений.
  /// Сесія зберігається на пристрої між тестами, тому без цього результат залежав би від попереднього тесту.
  Future<void> startSignedOut() async {
    await pumpWidget(const AuthApp());
    await pump(const Duration(seconds: 1));
    final logout = find.text(logoutButton);
    if (logout.evaluate().isNotEmpty) await tapAndWait(logout);
    await pumpUntilFound(find.text(loginButton));
  }
}
