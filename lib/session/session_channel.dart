import 'package:ipc_bridge/ipc_bridge.dart';

/// Як Auth робить сесію доступною іншим застосункам. На кожній платформі — свій механізм,
/// тому це стратегія з двома реалізаціями.
abstract interface class SessionChannel {
  /// Прочитати збережену сесію при старті.
  Future<({String? account, String? token})> restore();

  /// Опублікувати нову сесію.
  Future<void> publish(String account, String token);

  /// Завершити сесію для всіх застосунків.
  Future<void> clear();
}

/// Android: сесія лежить у приватних SharedPreferences Auth. Інші застосунки отримують її
/// лише через сервіси (Messenger, AIDL), а про зміни дізнаються push-ем через AIDL-callback.
class AndroidSessionChannel implements SessionChannel {
  AndroidSessionChannel(this._ipc, this._log);

  final IpcBridge _ipc;
  final IpcLog _log;

  @override
  Future<({String? account, String? token})> restore() => _ipc.sessionGet();

  @override
  Future<void> publish(String account, String token) =>
      _log.call('sessionSet → push "login" клієнтам', () => _ipc.sessionSet(account, token));

  @override
  Future<void> clear() => _log.call('sessionClear → push "logout" клієнтам', _ipc.sessionClear);
}

/// iOS: сервісів немає, тому Auth кладе сесію у спільні сховища і «будить» інші застосунки
/// Darwin-сповіщенням: токен — у Keychain access group, акаунт — у App Group.
class IosSessionChannel implements SessionChannel {
  IosSessionChannel(this._ipc, this._log);

  final IpcBridge _ipc;
  final IpcLog _log;

  @override
  Future<({String? account, String? token})> restore() async {
    // Без entitlements сховища недоступні: тоді просто стартуємо без сесії.
    final token = await _log.call('keychainRead(token)', () => _ipc.keychainRead(IpcIds.sharedTokenKey));
    final shared = await _log.call('appGroupRead(account)', () => _ipc.appGroupRead(IpcIds.sharedAccountKey));
    return (account: _nonEmpty(shared?.userDefaults), token: _nonEmpty(token));
  }

  @override
  Future<void> publish(String account, String token) => _write(account: account, token: token);

  /// Порожні значення означають «сесії немає».
  @override
  Future<void> clear() => _write(account: '', token: '');

  Future<void> _write({required String account, required String token}) async {
    await _log.call('keychainWrite(token)', () => _ipc.keychainWrite(IpcIds.sharedTokenKey, token));
    // Показуємо лише ім'я файлу: повний шлях до контейнера групи довгий і містить шлях користувача.
    await _log.call('appGroupWrite(account)', () async {
      final path = await _ipc.appGroupWrite(IpcIds.sharedAccountKey, account);
      return path?.split('/').last;
    });
    await _log.call(
        'Darwin "session.changed"', () => _ipc.postDarwinNotification(IpcIds.darwinSessionChanged));
  }

  static String? _nonEmpty(String? s) => (s == null || s.isEmpty) ? null : s;
}
