import '../models/nutrition_models.dart';

abstract class NutritionRepository {
  Future<NutritionGoals> getGoals();

  Future<void> updateGoals(NutritionGoals goals);

  Future<DailyNutritionSummary> getDailySummary(String dateKey);

  Future<int> saveMeal(Meal meal, {bool saveToFrequentFoods = true});

  Future<void> deleteMeal(int mealId);

  Future<void> deleteMealItem(int mealItemId);

  Future<List<FrequentFood>> getFrequentFoods({int limit = 20});

  Future<void> upsertFrequentFoodFromItem(MealItem item);

  Future<void> deleteFrequentFood(int id);
}
