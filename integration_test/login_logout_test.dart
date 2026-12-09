import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('вхід і вихід', (tester) async {
    await tester.startSignedOut();
    expect(find.textContaining('Ніхто не залогінений'), findsOneWidget);

    await tester.tapAndWait(find.text('taras@company.demo'));
    await tester.tapAndWait(find.text(loginButton));
    await tester.pumpUntilFound(find.textContaining('taras@company.demo\ntok_'));

    await tester.tapAndWait(find.text(logoutButton));
    await tester.pumpUntilFound(find.textContaining('Ніхто не залогінений'));
  });
}
