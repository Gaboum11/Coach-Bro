import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrat_tracker/app.dart';
import 'package:gymrat_tracker/data/database/app_database.dart';
import 'package:gymrat_tracker/presentation/providers/database_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('GymRatTrackerApp renders Dashboard with seeded Day 1 workout', (
    WidgetTester tester,
  ) async {
    AppDatabase.ensureInitializedForDesktopOrTest();
    final testDb = AppDatabase(customPath: inMemoryDatabasePath);

    await tester.runAsync(() async {
      await testDb.database;
      await testDb.setSetting('gymbro_tour_v4_seen', '1');
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: const GymRatTrackerApp(),
      ),
    );

    // Permite resolver los FutureProviders respaldados por el isolate de sqflite_ffi
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 120));
      });
      await tester.pump();
      if (find.text('Día 1: Pecho y Tríceps').evaluate().isNotEmpty) {
        break;
      }
    }

    expect(find.text('GymRat Tracker'), findsOneWidget);
    expect(find.text('Día 1: Pecho y Tríceps'), findsWidgets);
    expect(find.text('Iniciar Entreno'), findsOneWidget);
    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Rutina'), findsOneWidget);
    expect(find.text('Nutrición'), findsOneWidget);
    expect(find.text('Progreso'), findsOneWidget);

    await tester.runAsync(() async {
      await testDb.close();
    });
  });
}
