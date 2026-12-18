import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_utils.dart';
import '../../core/utils/unit_converter.dart';
import '../../domain/models/progress_models.dart';
import 'database_provider.dart';

class WeightDisplayUnitNotifier extends Notifier<WeightUnit> {
  @override
  WeightUnit build() => WeightUnit.kg;

  void setUnit(WeightUnit unit) => state = unit;
}

final weightDisplayUnitProvider =
    NotifierProvider<WeightDisplayUnitNotifier, WeightUnit>(
      WeightDisplayUnitNotifier.new,
    );

final bodyWeightHistoryProvider = FutureProvider<List<BodyWeightEntry>>((
  ref,
) async {
  return ref.watch(progressRepositoryProvider).getBodyWeightHistory(limit: 30);
});

final latestBodyWeightProvider = FutureProvider<BodyWeightEntry?>((ref) async {
  return ref.watch(progressRepositoryProvider).getLatestBodyWeight();
});

final todayStepsProvider = FutureProvider<DailyStepsEntry>((ref) async {
  return ref
      .watch(progressRepositoryProvider)
      .getDailySteps(AppDateUtils.todayKey());
});

class ProgressController {
  ProgressController(this._ref);

  final Ref _ref;

  Future<void> logWeight({
    required double value,
    required WeightUnit unit,
    String? notes,
  }) async {
    final kg = UnitConverter.convert(value, unit, WeightUnit.kg);
    await _ref
        .read(progressRepositoryProvider)
        .logBodyWeight(weightKg: kg, notes: notes);
    _ref.invalidate(bodyWeightHistoryProvider);
    _ref.invalidate(latestBodyWeightProvider);
  }

  Future<void> setTodaySteps(int steps) async {
    await _ref
        .read(progressRepositoryProvider)
        .updateDailySteps(dateKey: AppDateUtils.todayKey(), steps: steps);
    _ref.invalidate(todayStepsProvider);
  }

  Future<void> addTodaySteps(int delta) async {
    final current = await _ref
        .read(progressRepositoryProvider)
        .getDailySteps(AppDateUtils.todayKey());
    await setTodaySteps(current.steps + delta);
  }
}

final progressControllerProvider = Provider<ProgressController>((ref) {
  return ProgressController(ref);
});
