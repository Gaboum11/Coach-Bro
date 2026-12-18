import '../models/progress_models.dart';

abstract class ProgressRepository {
  Future<List<BodyWeightEntry>> getBodyWeightHistory({int limit = 30});

  Future<BodyWeightEntry?> getLatestBodyWeight();

  Future<void> logBodyWeight({
    required double weightKg,
    DateTime? date,
    String? notes,
  });

  Future<DailyStepsEntry> getDailySteps(String dateKey);

  Future<void> updateDailySteps({
    required String dateKey,
    required int steps,
  });
}
