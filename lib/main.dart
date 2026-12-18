import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/database/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppDatabase.ensureInitializedForDesktopOrTest();

  runApp(
    const ProviderScope(
      child: GymRatTrackerApp(),
    ),
  );
}
