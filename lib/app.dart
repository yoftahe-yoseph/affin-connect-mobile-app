import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/main_shell_screen.dart';
import 'state/app_state.dart';
import 'theme/affin_theme.dart';

class AffinConnectApp extends StatelessWidget {
  final AppState appState;

  const AffinConnectApp({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: Consumer<AppState>(
        builder: (context, state, _) {
          return MaterialApp(
            title: 'Affin Connect',
            debugShowCheckedModeBanner: false,
            theme: AffinTheme.lightTheme(),
            darkTheme: AffinTheme.darkTheme(),
            themeMode: state.themeMode,
            home: const MainShellScreen(),
          );
        },
      ),
    );
  }
}
