import 'package:flutter_test/flutter_test.dart';
import 'package:gymrat_tracker/core/constants/app_constants.dart';
import 'package:gymrat_tracker/core/utils/date_utils.dart';
import 'package:gymrat_tracker/core/utils/unit_converter.dart';
import 'package:gymrat_tracker/data/database/app_database.dart';
import 'package:gymrat_tracker/data/repositories/nutrition_repository_impl.dart';
import 'package:gymrat_tracker/data/repositories/progress_repository_impl.dart';
import 'package:gymrat_tracker/data/repositories/workout_repository_impl.dart';
import 'package:gymrat_tracker/domain/models/nutrition_models.dart';
import 'package:gymrat_tracker/domain/models/workout_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase appDb;
  late WorkoutRepositoryImpl workoutRepo;
  late NutritionRepositoryImpl nutritionRepo;
  late ProgressRepositoryImpl progressRepo;

  setUp(() async {
    AppDatabase.ensureInitializedForDesktopOrTest();
    appDb = AppDatabase(customPath: inMemoryDatabasePath);
    workoutRepo = WorkoutRepositoryImpl(appDb);
    nutritionRepo = NutritionRepositoryImpl(appDb);
    progressRepo = ProgressRepositoryImpl(appDb);
  });

  tearDown(() async {
    await appDb.close();
  });

  test('preloads all 5 routine days with variants and cardio finishers', () async {
    final days = await workoutRepo.getRoutineDays();

    expect(days.length, 5);
    expect(days[0].title, contains('Pecho y Tríceps'));
    expect(days[0].exercises.length, 5);
    expect(days[0].cardioFinisher, contains('caminadora inclinada'));
    expect(days[0].exercises[0].variants.length, 2);
    expect(days[0].exercises[3].isDropSetLast, isTrue);
    expect(days[0].exercises[4].isSuperset, isTrue);

    expect(days[1].title, contains('Espalda y Bíceps'));
    expect(days[1].cardioFinisher, contains('HIIT'));

    expect(days[2].title, contains('Pierna Completa'));
    expect(days[2].exercises.length, 5);

    expect(days[3].title, contains('Hombros y Core'));
    expect(days[3].exercises[1].isDropSetLast, isTrue);
    expect(days[3].cardioFinisher, contains('20 min'));

    expect(days[4].title, contains('Upper/Lower Metabólico'));
    expect(days[4].cardioFinisher, contains('StairMaster'));
  });

  test('tracks active workout with variant execution, history and PRs', () async {
    final days = await workoutRepo.getRoutineDays();
    final day1 = days.first;
    final bench = day1.exercises.first;
    final smithVariant = bench.variants.last;

    final session1 = await workoutRepo.startWorkoutSession(day1.id);
    await workoutRepo.upsertSetLog(
      WorkoutSetLog(
        sessionId: session1.id,
        routineExerciseId: bench.id,
        executedExerciseName: smithVariant.name,
        variantId: smithVariant.id,
        setNumber: 1,
        weight: 80,
        unit: WeightUnit.kg,
        reps: 10,
        completed: true,
        exerciseNotes: 'Banco libre ocupado',
        loggedAt: DateTime.now(),
      ),
    );
    await workoutRepo.completeWorkoutSession(session1.id);

    // Next recommended day should advance to Day 2
    final nextRecommended = await workoutRepo.getRecommendedRoutineDay();
    expect(nextRecommended.dayNumber, 2);

    // Historical reference for exercise returns exact executed variant
    final history = await workoutRepo.getLastHistoryForExercise(
      routineExerciseId: bench.id,
    );
    expect(history, isNotNull);
    expect(history!.executedExerciseName, smithVariant.name);
    expect(history.sets.first.weight, 80);

    // PRs calculated accurately
    final prs = await workoutRepo.getPersonalRecords();
    expect(prs.length, 1);
    expect(prs.first.exerciseName, smithVariant.name);
    expect(prs.first.estimated1RmKg, closeTo(106.67, 0.1));
  });

  test('saves granular meal items and builds Frequent Foods catalog', () async {
    final today = AppDateUtils.todayKey();
    final goals = await nutritionRepo.getGoals();
    expect(goals.proteinGoalG, AppConstants.defaultProteinGoalG);

    final meal = Meal(
      dateKey: today,
      mealType: MealType.lunch,
      coachFeedback: 'Buena carga de proteína para pierna.',
      loggedAt: DateTime.now(),
      items: const [
        MealItem(
          name: 'Costilla de res en sopa (sin hueso)',
          estimatedQuantity: '180 g',
          grams: 180,
          confidence: 'alta',
          calories: 340,
          proteinG: 38.0,
          carbsG: 0.0,
          fatG: 20.0,
        ),
        MealItem(
          name: 'Yuca cocida',
          estimatedQuantity: '150 g',
          grams: 150,
          confidence: 'confirmada',
          calories: 240,
          proteinG: 2.0,
          carbsG: 57.0,
          fatG: 0.4,
        ),
      ],
    );

    await nutritionRepo.saveMeal(meal);

    final summary = await nutritionRepo.getDailySummary(today);
    expect(summary.meals.length, 1);
    expect(summary.meals.first.items.length, 2);
    expect(summary.totalCalories, 580);
    expect(summary.totalProteinG, 40.0);
    expect(summary.remainingProteinG, 140.0);

    final frequent = await nutritionRepo.getFrequentFoods();
    expect(frequent.length, 2);
  });

  test('seeds default body weight 94.2 kg and tracks steps', () async {
    final latestWeight = await progressRepo.getLatestBodyWeight();
    expect(latestWeight, isNotNull);
    expect(latestWeight!.weightKg, AppConstants.defaultBodyWeightKg);

    final today = AppDateUtils.todayKey();
    await progressRepo.updateDailySteps(dateKey: today, steps: 8500);
    final steps = await progressRepo.getDailySteps(today);
    expect(steps.steps, 8500);
    expect(steps.goal, AppConstants.defaultDailyStepsGoal);
  });

  test('auto-repairs empty routine_exercises on open (v3->v4 recovery)', () async {
    final rawDb = await appDb.database;
    // Simula el fallo de migración v2->v3 donde routine_exercises quedó vacío
    await rawDb.delete('routine_exercises');
    final brokenDays = await workoutRepo.getRoutineDays();
    expect(brokenDays.first.exercises, isEmpty);

    // Al reabrir (o ejecutar reparación en onOpen/onUpgrade), debe restaurar todo
    await appDb.close();
    final repairedDb = AppDatabase(customPath: inMemoryDatabasePath);
    final repairedRepo = WorkoutRepositoryImpl(repairedDb);
    final restoredDays = await repairedRepo.getRoutineDays();
    expect(restoredDays.length, 5);
    expect(restoredDays.first.exercises.length, 5);
    expect(restoredDays[3].exercises.length, 5);
    await repairedDb.close();
  });
}
