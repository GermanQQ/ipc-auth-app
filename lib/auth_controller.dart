import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:ipc_bridge/ipc_bridge.dart';

import 'session/session_channel.dart';
import 'theme.dart';

/// Логіка Auth: сесія, її публікація і запити входу.
/// Messenger/AIDL/Broadcast обслуговує native навіть без UI; сюди приходять лише події для екрана.
class AuthController extends ChangeNotifier {
  AuthController({IpcBridge? ipc, AppLinks? appLinks})
    : _ipc = ipc ?? IpcBridge.instance,
      _appLinks = appLinks ?? AppLinks() {
    _session = Platform.isAndroid ? AndroidSessionChannel(_ipc, log) : IosSessionChannel(_ipc, log);
  }

  final IpcBridge _ipc;
  final AppLinks _appLinks;
  late final SessionChannel _session;
  final log = IpcLog();
  final _subscriptions = <StreamSubscription<Object?>>[];

  int? pid;

  /// null — ніхто не залогінений.
  String? account;
  String? token;

  bool get signedIn => account != null;

  String selectedAccount = demoAccounts.first;

  /// Лічильник запитів від інших застосунків.
  int incomingRequests = 0;
  String? lastRequestVia;

  /// authdemo://login?client=…&callback=…&state=…
  Uri? pendingLogin;

  /// Білий список: клієнт → єдина дозволена адреса повернення (як redirect_uri в OAuth 2.0).
  static final registeredClients = {'Shop': Uri.parse('${IpcIds.shopScheme}://auth')};

  /// null, якщо клієнт невідомий або callback не збігається.
  static Uri? trustedCallback(Uri request) {
    final registered = registeredClients[request.queryParameters['client']];
    if (registered == null) return null;
    final asked = request.queryParameters['callback'];
    if (asked != null && asked != registered.toString()) return null;
    return registered;
  }

  void start() {
    _ipc.pid().then((p) => _update(() => pid = p));
    _subscriptions
      ..add(_ipc.events.listen(_onIpcEvent))
      ..add(_appLinks.uriLinkStream.listen(_onDeepLink));
    _restore();
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    log.dispose();
    super.dispose();
  }

  void selectAccount(String value) => _update(() => selectedAccount = value);

  // ── Сесія ──

  Future<void> login() async {
    final newToken = _generateToken();
    await _session.publish(selectedAccount, newToken);
    _update(() {
      account = selectedAccount;
      token = newToken;
    });
  }

  Future<void> logout() async {
    await _session.clear();
    _setSignedOut();
  }

  Future<void> _restore() async {
    final saved = await _session.restore();
    _update(() {
      account = saved.account;
      token = saved.token;
    });
  }

  // ── Запит входу через deep link ──

  Future<void> answerLoginRequest({required bool allow}) async {
    final request = pendingLogin;
    if (request == null) return;
    if (allow && !signedIn) await login();

    _update(() => pendingLogin = null);
    final callback = trustedCallback(request);
    if (callback == null) {
      return log.add(IpcLogKind.error, 'відмова: невідомий клієнт або чужа адреса повернення');
    }

    // Спрощення демо: токен у посиланні. На проді — одноразовий code + PKCE (RFC 7636).
    final state = request.queryParameters['state'];
    final reply = callback.replace(
      queryParameters: {
        if (allow) ...{'account': account!, 'token': token!} else 'error': 'denied',
        'state': ?state,
      },
    );
    await log.call('openUrl $reply', () => _ipc.openUrl(reply.toString()));
  }

  void _onDeepLink(Uri uri) {
    _countRequest('deep link');
    log.add(IpcLogKind.incoming, 'deep link $uri');
    if (uri.host != 'login') return;
    if (trustedCallback(uri) == null) {
      return log.add(IpcLogKind.error, 'відхилено запит: невідомий клієнт або чужа адреса повернення');
    }
    _update(() => pendingLogin = uri);
  }

  // ── Запити від інших застосунків (Android) ──

  void _onIpcEvent(IpcEvent event) {
    log.add(IpcLogKind.incoming, event.toString());
    switch (event.type) {
      case IpcEventType.messengerWhoIsLoggedIn:
        _countRequest('Messenger: хто залогінений?');
      case IpcEventType.aidlGetToken:
        _countRequest('AIDL: getToken()');
      case IpcEventType.broadcastLogout:
        _countRequest('Broadcast: LOGOUT');
        // Сесію вже очистив native receiver.
        _setSignedOut();
    }
  }

  void _countRequest(String via) => _update(() {
    incomingRequests++;
    lastRequestVia = via;
  });

  void _setSignedOut() => _update(() {
    account = null;
    token = null;
  });

  void _update(VoidCallback change) {
    change();
    notifyListeners();
  }

  /// На проді — OAuth access token від сервера.
  static String _generateToken() {
    final random = Random.secure();
    return 'tok_${List.generate(8, (_) => random.nextInt(16).toRadixString(16)).join()}';
  }
}
