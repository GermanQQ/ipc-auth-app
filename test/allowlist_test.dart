import 'package:flutter_test/flutter_test.dart';
import 'package:ipc_auth/auth_controller.dart';

void main() {
  test('лише зареєстрований клієнт і його адреса', () {
    expect(AuthController.trustedCallback(Uri.parse('authdemo://login?client=Shop&callback=shopdemo://auth')).toString(), 'shopdemo://auth');
    expect(AuthController.trustedCallback(Uri.parse('authdemo://login?client=Shop')).toString(), 'shopdemo://auth');
    expect(AuthController.trustedCallback(Uri.parse('authdemo://login?client=Shop&callback=evil://x')), isNull);
    expect(AuthController.trustedCallback(Uri.parse('authdemo://login?client=Evil&callback=shopdemo://auth')), isNull);
  });
}
