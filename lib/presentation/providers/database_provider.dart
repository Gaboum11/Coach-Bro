import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/repositories/nutrition_repository_impl.dart';
import '../../data/repositories/progress_repository_impl.dart';
import '../../data/repositories/workout_repository_impl.dart';
import '../../data/services/gemini_nutrition_service.dart';
import '../../data/services/image_storage_service.dart';
import '../../domain/repositories/nutrition_repository.dart';
import '../../domain/repositories/progress_repository.dart';
import '../../domain/repositories/workout_repository.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() {
    db.close();
  });
  return db;
});

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  return WorkoutRepositoryImpl(ref.watch(appDatabaseProvider));
});

final nutritionRepositoryProvider = Provider<NutritionRepository>((ref) {
  return NutritionRepositoryImpl(ref.watch(appDatabaseProvider));
});

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepositoryImpl(ref.watch(appDatabaseProvider));
});

final geminiNutritionServiceProvider = Provider<GeminiNutritionService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return GeminiNutritionService(
    apiKeyResolver: () => db.getSetting('gemini_api_key'),
  );
});

final imageStorageServiceProvider = Provider<ImageStorageService>((ref) {
  return ImageStorageService();
});
