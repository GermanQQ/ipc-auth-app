import 'package:ipc_bridge/ipc_bridge.dart';

/// Як Auth публікує сесію для інших застосунків: окрема реалізація для кожної платформи.
abstract interface class SessionChannel {
  Future<({String? account, String? token})> restore();

  Future<void> publish(String account, String token);

  Future<void> clear();
}

/// Android: сесія в native (SessionStore), клієнти читають її через Messenger/AIDL і отримують push.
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

/// iOS: токен у спільний Keychain, акаунт в App Group, потім Darwin-сигнал.
class IosSessionChannel implements SessionChannel {
  IosSessionChannel(this._ipc, this._log);

  final IpcBridge _ipc;
  final IpcLog _log;

  @override
  Future<({String? account, String? token})> restore() async {
    final token = await _log.call('keychainRead(token)', () => _ipc.keychainRead(IpcIds.sharedTokenKey));
    final shared = await _log.call('appGroupRead(account)', () => _ipc.appGroupRead(IpcIds.sharedAccountKey));
    return (account: _nonEmpty(shared), token: _nonEmpty(token));
  }

  @override
  Future<void> publish(String account, String token) => _write(account: account, token: token);

  /// Порожні значення = сесії немає.
  @override
  Future<void> clear() => _write(account: '', token: '');

  Future<void> _write({required String account, required String token}) async {
    await _log.call('keychainWrite(token)', () => _ipc.keychainWrite(IpcIds.sharedTokenKey, token));
    await _log.call('appGroupWrite(account)', () => _ipc.appGroupWrite(IpcIds.sharedAccountKey, account));
    await _log.call('Darwin "session.changed"', () => _ipc.postDarwinNotification(IpcIds.darwinSessionChanged));
  }

  static String? _nonEmpty(String? s) => (s == null || s.isEmpty) ? null : s;
}
