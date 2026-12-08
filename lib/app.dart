import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'ui/auth_page.dart';

class AuthApp extends StatelessWidget {
  const AuthApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: authName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AuthColors.background,
          colorScheme: const ColorScheme.dark(primary: AuthColors.green, surface: AuthColors.panel),
          fontFamily: 'monospace',
          fontFamilyFallback: const ['Menlo', 'Courier', 'Roboto Mono'],
          useMaterial3: true,
        ),
        home: const AuthPage(),
      );
}
