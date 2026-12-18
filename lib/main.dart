import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/firebase_options.dart';
import 'data/database/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppDatabase.ensureInitializedForDesktopOrTest();

  // Inicialización offline-first segura de Firebase (Android / Web).
  // Si el dispositivo no tiene red o corre en desktop sin plugin nativo, la app
  // sigue operando al 100% con SQLite local.
  if (kIsWeb || defaultTargetPlatform == TargetPlatform.android) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (_) {
      // Fallback silencioso a modo 100% offline.
    }
  }

  runApp(
    const ProviderScope(
      child: GymRatTrackerApp(),
    ),
  );
}
