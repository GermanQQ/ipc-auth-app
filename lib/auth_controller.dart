import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:ipc_bridge/ipc_bridge.dart';

import 'session/session_channel.dart';
import 'theme.dart';

/// Уся логіка Auth: тримає сесію, публікує її для інших застосунків і обробляє їхні запити.
///
/// Запити по Messenger / AIDL / Broadcast обробляє нативний код (він працює, навіть коли UI
/// не відкритий); сюди приходять лише події про них, щоб показати на екрані.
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

  /// Поточна сесія; null — ніхто не залогінений.
  String? account;
  String? token;

  bool get signedIn => account != null;

  /// Акаунт, обраний для входу.
  String selectedAccount = demoAccounts.first;

  /// Скільки разів інші застосунки зверталися до Auth і яким механізмом востаннє.
  int incomingRequests = 0;
  String? lastRequestVia;

  /// Запит входу від іншого застосунку: authdemo://login?client=Shop&callback=shopdemo://auth
  Uri? pendingLogin;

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

  // ───────────────────────── сесія ─────────────────────────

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

  // ───────────────────────── запит входу через deep link ─────────────────────────

  /// Відповісти на [pendingLogin]: повернути користувача в застосунок-клієнт з токеном або помилкою.
  Future<void> answerLoginRequest({required bool allow}) async {
    final request = pendingLogin;
    if (request == null) return;
    if (allow && !signedIn) await login();

    final callback = Uri.parse(request.queryParameters['callback'] ?? '${IpcIds.shopScheme}://auth');
    final reply = callback.replace(
      queryParameters: allow ? {'account': account!, 'token': token!} : {'error': 'denied'},
    );
    _update(() => pendingLogin = null);
    await log.call('openUrl $reply', () => _ipc.openUrl(reply.toString()));
  }

  void _onDeepLink(Uri uri) {
    _countRequest('deep link');
    log.add(IpcLogKind.incoming, 'deep link $uri');
    if (uri.host == 'login') _update(() => pendingLogin = uri);
  }

  // ───────────────────────── запити від інших застосунків (Android) ─────────────────────────

  void _onIpcEvent(IpcEvent event) {
    log.add(IpcLogKind.incoming, event.toString());
    switch (event.type) {
      case IpcEventType.messengerWhoIsLoggedIn:
        _countRequest('Messenger: хто залогінений?');
      case IpcEventType.aidlGetToken:
        _countRequest('AIDL: getToken()');
      case IpcEventType.broadcastLogout:
        _countRequest('Broadcast: LOGOUT');
        // Сесію вже очистив receiver у native, тут лише оновлюємо екран.
        _setSignedOut();
    }
  }

  // ───────────────────────── допоміжне ─────────────────────────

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

  /// Демо-токен. У реальному брокері це був би OAuth access token від сервера.
  static String _generateToken() {
    final random = Random.secure();
    return 'tok_${List.generate(8, (_) => random.nextInt(16).toRadixString(16)).join()}';
  }
}
