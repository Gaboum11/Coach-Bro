import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/models/nutrition_models.dart';
import '../../domain/repositories/nutrition_repository.dart';
import '../database/app_database.dart';

class NutritionRepositoryImpl implements NutritionRepository {
  NutritionRepositoryImpl(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<NutritionGoals> getGoals() async {
    final db = await _appDatabase.database;
    final rows = await db.query('user_goals', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      return const NutritionGoals(
        proteinGoalG: AppConstants.defaultProteinGoalG,
        caloriesGoal: AppConstants.defaultCaloriesGoal,
        carbsGoalG: AppConstants.defaultCarbsGoalG,
        fatGoalG: AppConstants.defaultFatGoalG,
        dailyStepsGoal: AppConstants.defaultDailyStepsGoal,
      );
    }
    final row = rows.first;
    return NutritionGoals(
      proteinGoalG: (row['protein_goal_g'] as num).toDouble(),
      caloriesGoal: row['calories_goal'] as int,
      carbsGoalG: (row['carbs_goal_g'] as num).toDouble(),
      fatGoalG: (row['fat_goal_g'] as num).toDouble(),
      dailyStepsGoal: row['daily_steps_goal'] as int,
    );
  }

  @override
  Future<void> updateGoals(NutritionGoals goals) async {
    final db = await _appDatabase.database;
    await db.insert(
      'user_goals',
      {
        'id': 1,
        'protein_goal_g': goals.proteinGoalG,
        'calories_goal': goals.caloriesGoal,
        'carbs_goal_g': goals.carbsGoalG,
        'fat_goal_g': goals.fatGoalG,
        'daily_steps_goal': goals.dailyStepsGoal,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<DailyNutritionSummary> getDailySummary(String dateKey) async {
    final db = await _appDatabase.database;
    final goals = await getGoals();

    final mealRows = await db.query(
      'meals',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      orderBy: 'logged_at DESC',
    );

    final meals = <Meal>[];
    for (final row in mealRows) {
      final mealId = row['id'] as int;
      final itemRows = await db.query(
        'meal_items',
        where: 'meal_id = ?',
        whereArgs: [mealId],
        orderBy: 'id ASC',
      );
      final items = itemRows
          .map(
            (i) => MealItem(
              id: i['id'] as int?,
              mealId: i['meal_id'] as int?,
              name: i['name'] as String,
              estimatedQuantity: i['estimated_quantity'] as String,
              grams: (i['grams'] as num?)?.toDouble(),
              confidence: i['confidence'] as String,
              calories: i['calories'] as int,
              proteinG: (i['protein_g'] as num).toDouble(),
              carbsG: (i['carbs_g'] as num).toDouble(),
              fatG: (i['fat_g'] as num).toDouble(),
            ),
          )
          .toList();

      meals.add(
        Meal(
          id: mealId,
          dateKey: row['date_key'] as String,
          mealType: MealTypeX.fromDb(row['meal_type'] as String),
          photoPath: row['photo_path'] as String?,
          notes: row['notes'] as String?,
          coachFeedback: row['coach_feedback'] as String?,
          loggedAt: DateTime.parse(row['logged_at'] as String),
          items: items,
        ),
      );
    }

    return DailyNutritionSummary(
      dateKey: dateKey,
      goals: goals,
      meals: meals,
    );
  }

  @override
  Future<int> saveMeal(Meal meal, {bool saveToFrequentFoods = true}) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final mealId = await txn.insert('meals', {
        'date_key': meal.dateKey,
        'meal_type': meal.mealType.dbValue,
        'photo_path': meal.photoPath,
        'notes': meal.notes,
        'coach_feedback': meal.coachFeedback,
        'logged_at': meal.loggedAt.toIso8601String(),
      });

      for (final item in meal.items) {
        await txn.insert('meal_items', {
          'meal_id': mealId,
          'name': item.name,
          'estimated_quantity': item.estimatedQuantity,
          'grams': item.grams,
          'confidence': item.confidence,
          'calories': item.calories,
          'protein_g': item.proteinG,
          'carbs_g': item.carbsG,
          'fat_g': item.fatG,
        });

        if (saveToFrequentFoods) {
          await _upsertFrequentFoodTxn(txn, item);
        }
      }

      return mealId;
    });
  }

  @override
  Future<void> deleteMeal(int mealId) async {
    final db = await _appDatabase.database;
    await db.delete('meals', where: 'id = ?', whereArgs: [mealId]);
  }

  @override
  Future<void> deleteMealItem(int mealItemId) async {
    final db = await _appDatabase.database;
    await db.delete('meal_items', where: 'id = ?', whereArgs: [mealItemId]);
  }

  @override
  Future<List<FrequentFood>> getFrequentFoods({int limit = 20}) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'frequent_foods',
      orderBy: 'use_count DESC, last_used_at DESC',
      limit: limit,
    );

    return rows
        .map(
          (row) => FrequentFood(
            id: row['id'] as int?,
            name: row['name'] as String,
            defaultQuantity: row['default_quantity'] as String,
            grams: (row['grams'] as num?)?.toDouble(),
            calories: row['calories'] as int,
            proteinG: (row['protein_g'] as num).toDouble(),
            carbsG: (row['carbs_g'] as num).toDouble(),
            fatG: (row['fat_g'] as num).toDouble(),
            useCount: row['use_count'] as int,
            lastUsedAt: DateTime.parse(row['last_used_at'] as String),
          ),
        )
        .toList();
  }

  @override
  Future<void> upsertFrequentFoodFromItem(MealItem item) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) => _upsertFrequentFoodTxn(txn, item));
  }

  Future<void> _upsertFrequentFoodTxn(Transaction txn, MealItem item) async {
    final normalizedName = item.name.trim();
    if (normalizedName.isEmpty) return;

    final existing = await txn.query(
      'frequent_foods',
      where: 'LOWER(name) = LOWER(?)',
      whereArgs: [normalizedName],
      limit: 1,
    );

    final nowIso = DateTime.now().toIso8601String();
    if (existing.isEmpty) {
      await txn.insert('frequent_foods', {
        'name': normalizedName,
        'default_quantity': item.estimatedQuantity,
        'grams': item.grams,
        'calories': item.calories,
        'protein_g': item.proteinG,
        'carbs_g': item.carbsG,
        'fat_g': item.fatG,
        'use_count': 1,
        'last_used_at': nowIso,
      });
    } else {
      final row = existing.first;
      await txn.update(
        'frequent_foods',
        {
          'default_quantity': item.estimatedQuantity,
          'grams': item.grams,
          'calories': item.calories,
          'protein_g': item.proteinG,
          'carbs_g': item.carbsG,
          'fat_g': item.fatG,
          'use_count': (row['use_count'] as int) + 1,
          'last_used_at': nowIso,
        },
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }

  @override
  Future<void> deleteFrequentFood(int id) async {
    final db = await _appDatabase.database;
    await db.delete('frequent_foods', where: 'id = ?', whereArgs: [id]);
  }
}
