import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'config/app_config.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (AppConfig.isFirebaseConfigured) {
    await Firebase.initializeApp(options: AppConfig.firebaseOptions);
  }

  final appState = AppState();
  await appState.initialize();

  runApp(AffinConnectApp(appState: appState));
}
