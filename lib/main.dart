import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ipc_bridge/ipc_bridge.dart';
import 'package:ipc_bridge/ipc_widgets.dart';

/// AUTH — «сервер» (репозиторій ipc-auth-app).
///
/// Застосунок, у якому користувач логіниться один раз. Він тримає сесію і роздає її
/// іншим застосункам компанії (Shop): відповідає на запити, видає токен, повідомляє про logout.
/// Так у реальному світі працюють Microsoft Authenticator (брокер для Outlook/Teams)
/// і Google Play Services.
void main() => runApp(const AuthApp());

/// Назва застосунку. Змінюється в одному місці.
const authName = 'Auth';

const _bg = Color(0xFF0A0E0D);
const _panel = Color(0xFF111816);
const _green = Color(0xFF39FF88);
const _amber = Color(0xFFFFB547);
const _cyan = Color(0xFF4DD0E1);
const _red = Color(0xFFFF5C5C);
const _dim = Color(0xFF6B7F78);
const _mono = 'monospace';

const _accounts = ['olena@company.demo', 'taras@company.demo'];

class AuthApp extends StatelessWidget {
  const AuthApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: authName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: _bg,
          colorScheme: const ColorScheme.dark(primary: _green, surface: _panel),
          fontFamily: _mono,
          fontFamilyFallback: const ['Menlo', 'Courier', 'Roboto Mono'],
          useMaterial3: true,
        ),
        home: const AuthHome(),
      );
}

class AuthHome extends StatefulWidget {
  const AuthHome({super.key});

  @override
  State<AuthHome> createState() => _AuthHomeState();
}

class _AuthHomeState extends State<AuthHome> {
  final _ipc = IpcBridge.instance;
  final _log = EventLogController();
  final _appLinks = AppLinks();
  final _subs = <StreamSubscription<dynamic>>[];

  int? _pid;
  int _incoming = 0;
  String? _lastFrom;

  String _selected = _accounts.first;
  String? _account; // поточна сесія
  String? _token;

  /// Запит входу від іншого застосунку: authdemo://login?client=Shop&callback=shopdemo://auth
  Uri? _pendingLogin;

  @override
  void initState() {
    super.initState();
    _ipc.pid().then((p) => setState(() => _pid = p));
    _subs.add(_ipc.events.listen(_onEvent));
    _subs.add(_appLinks.uriLinkStream.listen(_onDeepLink));
    _restoreSession();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _log.dispose();
    super.dispose();
  }

  // ───────────────────────────── сесія ─────────────────────────────

  Future<void> _restoreSession() async {
    if (Platform.isAndroid) {
      final s = await _ipc.sessionGet();
      setState(() {
        _account = s['account'] as String?;
        _token = s['token'] as String?;
      });
    } else {
      final t = await _ipc.keychainRead(IpcIds.sharedTokenKey).catchError((_) => null);
      final g = await _ipc.appGroupRead(IpcIds.sharedAccountKey).catchError((_) => <String, dynamic>{});
      final a = g['userDefaults'] as String?;
      setState(() {
        _token = (t?.isEmpty ?? true) ? null : t;
        _account = (a?.isEmpty ?? true) ? null : a;
      });
    }
  }

  String _newToken() {
    final r = Random();
    return 'tok_${List.generate(8, (_) => r.nextInt(16).toRadixString(16)).join()}';
  }

  Future<void> _login() async {
    final token = _newToken();
    if (Platform.isAndroid) {
      // Зберігаємо в приватні SharedPreferences і пушимо «login:…» усім AIDL-клієнтам.
      await _run('sessionSet → push клієнтам', () => _ipc.sessionSet(_selected, token));
    } else {
      // iOS: ділимося через спільні сховища і будимо Shop Darwin-сповіщенням.
      await _run('keychainWrite(token)', () => _ipc.keychainWrite(IpcIds.sharedTokenKey, token));
      await _run('appGroupWrite(account)', () => _ipc.appGroupWrite(IpcIds.sharedAccountKey, _selected));
      await _run('Darwin "session.changed"', () => _ipc.postDarwinNotification(IpcIds.darwinSessionChanged));
    }
    setState(() {
      _account = _selected;
      _token = token;
    });
  }

  Future<void> _logout({String reason = 'кнопка'}) async {
    if (Platform.isAndroid) {
      await _run('sessionClear → push "logout"', _ipc.sessionClear);
    } else {
      await _run('keychainWrite(token = "")', () => _ipc.keychainWrite(IpcIds.sharedTokenKey, ''));
      await _run('appGroupWrite(account = "")', () => _ipc.appGroupWrite(IpcIds.sharedAccountKey, ''));
      await _run('Darwin "session.changed"', () => _ipc.postDarwinNotification(IpcIds.darwinSessionChanged));
    }
    setState(() {
      _account = null;
      _token = null;
    });
  }

  // ───────────────────────────── вхідні події ─────────────────────────────

  void _onDeepLink(Uri uri) {
    _bump('deep link');
    _log.add('🔗 $uri');
    if (uri.host == 'login') setState(() => _pendingLogin = uri);
  }

  void _onEvent(IpcEvent e) {
    _log.add('⬅ $e');
    switch (e.type) {
      case 'messenger_who_is_logged_in':
        _bump('Messenger: хто залогінений?');
      case 'aidl_get_token':
        _bump('AIDL: getToken()');
      case 'broadcast_logout':
        _bump('Broadcast: LOGOUT');
        // Сесію вже очистив receiver у native; оновлюємо UI.
        setState(() {
          _account = null;
          _token = null;
        });
    }
  }

  void _bump(String from) => setState(() {
        _incoming++;
        _lastFrom = from;
      });

  /// Відповідь на запит входу: повертаємо користувача у застосунок-клієнт з результатом.
  Future<void> _answerLogin({required bool allow}) async {
    final req = _pendingLogin;
    if (req == null) return;
    if (allow && _token == null) await _login();
    final callback = Uri.parse(req.queryParameters['callback'] ?? '${IpcIds.shopScheme}://auth');
    final url = callback.replace(
      queryParameters: allow ? {'account': _account!, 'token': _token!} : {'error': 'denied'},
    );
    setState(() => _pendingLogin = null);
    await _run('openUrl $url', () => _ipc.openUrl(url.toString()));
  }

  Future<T?> _run<T>(String label, Future<T> Function() action) async {
    try {
      final r = await action();
      _log.add('✔ $label${r == null ? '' : ' → $r'}');
      return r;
    } on PlatformException catch (e) {
      _log.add('✖ $label: ${e.code} ${e.message ?? ''} ${e.details ?? ''}');
    } on MissingPluginException {
      _log.add('✖ $label: недоступно на цій платформі');
    }
    return null;
  }

  // ───────────────────────────── UI ─────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Header(pid: _pid),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                children: [
                  if (_pendingLogin != null) _loginRequestPanel(),
                  _sessionPanel(),
                  _CounterPanel(count: _incoming, lastFrom: _lastFrom),
                  if (Platform.isAndroid) const _ServicesPanel() else const _SharedStoragePanel(),
                ],
              ),
            ),
            SizedBox(height: 230, child: _Terminal(controller: _log)),
          ],
        ),
      ),
    );
  }

  Widget _loginRequestPanel() {
    final client = _pendingLogin!.queryParameters['client'] ?? '?';
    return _Panel(
      tag: 'LOGIN REQUEST',
      color: _amber,
      body: '$client просить вхід. Після «дозволити» $authName відкриє '
          '${_pendingLogin!.queryParameters['callback']} з токеном.',
      actions: [
        _TermButton(label: 'дозволити', color: _amber, filled: true, onTap: () => _answerLogin(allow: true)),
        _TermButton(label: 'відхилити', color: _red, onTap: () => _answerLogin(allow: false)),
      ],
    );
  }

  Widget _sessionPanel() {
    final signedIn = _account != null;
    return _Panel(
      tag: 'SESSION',
      color: signedIn ? _green : _dim,
      body: signedIn
          ? 'Користувач увійшов. Цю сесію отримають інші застосунки компанії.'
          : 'Ніхто не залогінений. Оберіть акаунт і увійдіть.',
      value: signedIn ? '$_account\n$_token' : null,
      extra: signedIn
          ? null
          : Wrap(
              spacing: 8,
              children: [
                for (final a in _accounts)
                  ChoiceChip(
                    label: Text(a, style: const TextStyle(fontSize: 12)),
                    selected: a == _selected,
                    selectedColor: _green.withValues(alpha: 0.25),
                    shape: const RoundedRectangleBorder(),
                    onSelected: (_) => setState(() => _selected = a),
                  ),
              ],
            ),
      actions: [
        if (!signedIn)
          _TermButton(label: 'login', color: _green, filled: true, onTap: _login)
        else
          _TermButton(label: 'logout', color: _red, onTap: _logout),
      ],
    );
  }
}

// ───────────────────────────── шапка ─────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.pid});

  final int? pid;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF1E2A26)))),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined, color: _green, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${authName.toUpperCase()}_SERVER',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 2)),
                const Text('тримає сесію, роздає її іншим', style: TextStyle(fontSize: 11, color: _dim)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Row(children: [
                _Pulse(),
                SizedBox(width: 6),
                Text('ONLINE', style: TextStyle(color: _green, fontSize: 12, fontWeight: FontWeight.w700)),
              ]),
              Text('pid ${pid ?? '…'}', style: const TextStyle(color: _dim, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Пульсуюча зелена точка «сервер працює».
class _Pulse extends StatefulWidget {
  const _Pulse();

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.25, end: 1.0).animate(_c),
        child: Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: _green,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: _green, blurRadius: 8)],
          ),
        ),
      );
}

// ───────────────────────────── панелі ─────────────────────────────

class _CounterPanel extends StatelessWidget {
  const _CounterPanel({required this.count, required this.lastFrom});

  final int count;
  final String? lastFrom;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _panel, border: Border.all(color: _green.withValues(alpha: 0.5))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('> ЗАПИТИ ВІД ІНШИХ ЗАСТОСУНКІВ',
                    style: TextStyle(color: _dim, fontSize: 11, letterSpacing: 1.2)),
                const SizedBox(height: 4),
                Text('last: ${lastFrom ?? '—'}', style: const TextStyle(color: _green, fontSize: 12)),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
            child: Text(
              count.toString().padLeft(3, '0'),
              key: ValueKey(count),
              style: const TextStyle(
                fontSize: 44,
                color: _green,
                fontWeight: FontWeight.w700,
                shadows: [Shadow(color: _green, blurRadius: 18)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Android: що Auth «хостить» для інших застосунків (оголошено в її маніфесті).
class _ServicesPanel extends StatelessWidget {
  const _ServicesPanel();

  @override
  Widget build(BuildContext context) {
    const rows = [
      ('receiver', 'IpcBroadcastReceiver', 'LOGOUT → вийти всюди', _amber),
      ('service ', 'MessengerService', 'хто залогінений?', _cyan),
      ('service ', 'AidlService', 'getToken() + push', _green),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: _panel, border: Border.all(color: const Color(0xFF1E2A26))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('[ EXPORTED COMPONENTS ]', style: TextStyle(color: _dim, fontSize: 12, letterSpacing: 1.5)),
          const SizedBox(height: 8),
          for (final (kind, name, what, color) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '$kind  ', style: const TextStyle(color: _dim, fontSize: 12)),
                TextSpan(text: name, style: TextStyle(color: color, fontSize: 12)),
                TextSpan(text: '\n          # $what', style: const TextStyle(color: _dim, fontSize: 11)),
              ])),
            ),
        ],
      ),
    );
  }
}

/// iOS: куди Auth кладе сесію, щоб її побачили інші застосунки.
class _SharedStoragePanel extends StatelessWidget {
  const _SharedStoragePanel();

  @override
  Widget build(BuildContext context) {
    const rows = [
      ('keychain ', 'TEAMID.com.ipcdemo.shared', 'token', _cyan),
      ('app group', 'group.com.ipcdemo.shared', 'account', _amber),
      ('darwin   ', 'com.ipcdemo.session.changed', 'сигнал «змінилось»', _green),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: _panel, border: Border.all(color: const Color(0xFF1E2A26))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('[ SHARED STORAGE ]', style: TextStyle(color: _dim, fontSize: 12, letterSpacing: 1.5)),
          const SizedBox(height: 8),
          for (final (kind, name, what, color) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '$kind  ', style: const TextStyle(color: _dim, fontSize: 12)),
                TextSpan(text: name, style: TextStyle(color: color, fontSize: 12)),
                TextSpan(text: '\n           # $what', style: const TextStyle(color: _dim, fontSize: 11)),
              ])),
            ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.tag,
    required this.color,
    required this.body,
    this.value,
    this.extra,
    this.actions = const [],
  });

  final String tag;
  final Color color;
  final String body;
  final String? value;
  final Widget? extra;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: _panel, border: Border(left: BorderSide(color: color, width: 3))),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('[ $tag ]', style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
          if (value != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              color: Colors.black,
              child: Text(value!, style: TextStyle(color: color, fontSize: 13, height: 1.4)),
            ),
          ],
          if (extra != null) ...[const SizedBox(height: 8), extra!],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ],
      ),
    );
  }
}

class _TermButton extends StatelessWidget {
  const _TermButton({required this.label, required this.color, required this.onTap, this.filled = false});

  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    const shape = RoundedRectangleBorder(borderRadius: BorderRadius.zero);
    final text = Text('\$ $label', style: const TextStyle(fontWeight: FontWeight.w700));
    return filled
        ? FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.black, shape: shape),
            onPressed: onTap,
            child: text,
          )
        : OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color), shape: shape),
            onPressed: onTap,
            child: text,
          );
  }
}

// ───────────────────────────── термінал ─────────────────────────────

/// Журнал як `tail -f`: кожен тип події має свій колір.
class _Terminal extends StatelessWidget {
  const _Terminal({required this.controller});

  final EventLogController controller;

  Color _color(String l) {
    if (l.contains('✖')) return _red;
    if (l.contains('🔗')) return _cyan;
    if (l.contains('⬅')) return _green;
    return Colors.white60;
  }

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
            child: Text('${authName.toLowerCase()}@ipc:~\$ tail -f ipc.log',
                style: const TextStyle(color: _dim, fontSize: 12)),
          ),
          Expanded(
            child: ValueListenableBuilder<List<String>>(
              valueListenable: controller,
              builder: (context, lines, _) => lines.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('waiting for connections…▍', style: TextStyle(color: _dim, fontSize: 12)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                      itemCount: lines.length,
                      itemBuilder: (_, i) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(lines[i], style: TextStyle(color: _color(lines[i]), fontSize: 11.5, height: 1.3)),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
