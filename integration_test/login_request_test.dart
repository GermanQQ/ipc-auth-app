import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ipc_bridge/ipc_bridge.dart';

import 'helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final received = find.textContaining('⬅ deep link');
  final rejected = find.textContaining('✖ відхилено запит');
  final loginRequest = find.text('[ LOGIN REQUEST ]');

  /// Справжній deep link через ОС: Auth відкриває authdemo:// сам собі.
  Future<void> openDeepLink(WidgetTester tester, String url) async {
    final before = received.evaluate().length;
    await IpcBridge.instance.openUrl(url);
    await tester.pumpUntil(() => received.evaluate().length > before);
  }

  testWidgets('відхиляє невідомого клієнта і чужу адресу повернення', (tester) async {
    await tester.startSignedOut();

    await openDeepLink(tester, 'authdemo://login?client=Evil&callback=shopdemo://auth&state=1');
    expect(rejected, findsOneWidget);

    await openDeepLink(tester, 'authdemo://login?client=Shop&callback=evil://steal&state=2');
    expect(rejected, findsNWidgets(2));
    expect(loginRequest, findsNothing);
  });

  testWidgets('показує запит входу від Shop', (tester) async {
    await tester.startSignedOut();

    await openDeepLink(tester, 'authdemo://login?client=Shop&callback=shopdemo://auth&state=3');
    expect(loginRequest, findsOneWidget);
    expect(find.textContaining('Shop просить вхід'), findsOneWidget);
    expect(rejected, findsNothing);
  });
}
