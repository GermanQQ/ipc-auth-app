import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';

import '../auth_controller.dart';
import '../theme.dart';
import 'widgets/exposed_components_panel.dart';
import 'widgets/request_counter.dart';
import 'widgets/server_header.dart';
import 'widgets/terminal_button.dart';
import 'widgets/terminal_log.dart';
import 'widgets/terminal_panel.dart';

/// Головний екран Auth у стилі серверної консолі.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _auth = AuthController()..start();

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _auth,
          builder: (context, _) => Column(
            children: [
              ServerHeader(pid: _auth.pid),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                  children: [
                    if (_auth.pendingLogin != null) _loginRequestPanel(_auth.pendingLogin!),
                    _sessionPanel(),
                    RequestCounter(count: _auth.incomingRequests, lastVia: _auth.lastRequestVia),
                    Platform.isAndroid ? ExposedComponentsPanel.android() : ExposedComponentsPanel.ios(),
                  ],
                ),
              ),
              SizedBox(height: 230, child: TerminalLog(log: _auth.log)),
            ],
          ),
        ),
      ),
    );
  }

  /// Інший застосунок відкрив authdemo://login і чекає на відповідь.
  Widget _loginRequestPanel(Uri request) {
    final client = request.queryParameters['client'] ?? '?';
    return TerminalPanel(
      tag: 'LOGIN REQUEST',
      color: AuthColors.amber,
      body: '$client просить вхід. Після «дозволити» $authName відкриє '
          '${AuthController.trustedCallback(request)} з токеном (адреса з білого списку).',
      actions: [
        TerminalButton(
          label: 'дозволити',
          color: AuthColors.amber,
          filled: true,
          onPressed: () => _auth.answerLoginRequest(allow: true),
        ),
        TerminalButton(
          label: 'відхилити',
          color: AuthColors.red,
          onPressed: () => _auth.answerLoginRequest(allow: false),
        ),
      ],
    );
  }

  Widget _sessionPanel() {
    final signedIn = _auth.signedIn;
    return TerminalPanel(
      tag: 'SESSION',
      color: signedIn ? AuthColors.green : AuthColors.dim,
      body: signedIn
          ? 'Користувач увійшов. Цю сесію отримають інші застосунки компанії.'
          : 'Ніхто не залогінений. Оберіть акаунт і увійдіть.',
      value: signedIn ? '${_auth.account}\n${_auth.token}' : null,
      extra: signedIn ? null : _accountPicker(),
      actions: [
        if (signedIn)
          TerminalButton(label: 'logout', color: AuthColors.red, onPressed: _auth.logout)
        else
          TerminalButton(label: 'login', color: AuthColors.green, filled: true, onPressed: _auth.login),
      ],
    );
  }

  Widget _accountPicker() => Wrap(
        spacing: 8,
        children: [
          for (final account in demoAccounts)
            ChoiceChip(
              label: Text(account, style: const TextStyle(fontSize: 12)),
              selected: account == _auth.selectedAccount,
              selectedColor: AuthColors.green.withValues(alpha: 0.25),
              shape: const RoundedRectangleBorder(),
              onSelected: (_) => _auth.selectAccount(account),
            ),
        ],
      );
}
