enum MealType {
  breakfast,
  lunch,
  postWorkout,
  dinner,
}

extension MealTypeX on MealType {
  String get dbValue => switch (this) {
    MealType.breakfast => 'desayuno',
    MealType.lunch => 'almuerzo',
    MealType.postWorkout => 'post_entreno',
    MealType.dinner => 'cena',
  };

  String get label => switch (this) {
    MealType.breakfast => 'Desayuno',
    MealType.lunch => 'Almuerzo',
    MealType.postWorkout => 'Post-entreno / Merienda',
    MealType.dinner => 'Cena',
  };

  static MealType fromDb(String value) => switch (value) {
    'desayuno' => MealType.breakfast,
    'almuerzo' => MealType.lunch,
    'post_entreno' => MealType.postWorkout,
    'cena' => MealType.dinner,
    _ => MealType.lunch,
  };
}

class Meal {
  const Meal({
    this.id,
    required this.dateKey,
    required this.mealType,
    this.photoPath,
    this.notes,
    this.coachFeedback,
    required this.loggedAt,
    this.items = const [],
  });

  final int? id;
  final String dateKey;
  final MealType mealType;
  final String? photoPath;
  final String? notes;
  final String? coachFeedback;
  final DateTime loggedAt;
  final List<MealItem> items;

  int get totalCalories => items.fold(0, (sum, i) => sum + i.calories);

  double get totalProteinG => items.fold(0.0, (sum, i) => sum + i.proteinG);

  double get totalCarbsG => items.fold(0.0, (sum, i) => sum + i.carbsG);

  double get totalFatG => items.fold(0.0, (sum, i) => sum + i.fatG);
}

class MealItem {
  const MealItem({
    this.id,
    this.mealId,
    required this.name,
    required this.estimatedQuantity,
    this.grams,
    this.confidence = 'alta',
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final int? id;
  final int? mealId;
  final String name;
  final String estimatedQuantity;
  final double? grams;
  final String confidence;
  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;

  /// Escala macros proporcionalmente cuando el usuario ajusta los gramos.
  MealItem scaledToGrams(double newGrams) {
    final baseGrams = grams ?? parseGramsFromText(estimatedQuantity);
    if (baseGrams == null || baseGrams <= 0 || newGrams <= 0) {
      return copyWith(
        grams: newGrams,
        estimatedQuantity: '${newGrams.toStringAsFixed(0)} g',
        confidence: 'confirmada',
      );
    }
    final factor = newGrams / baseGrams;
    return copyWith(
      grams: newGrams,
      estimatedQuantity: '${newGrams.toStringAsFixed(0)} g',
      calories: (calories * factor).round(),
      proteinG: double.parse((proteinG * factor).toStringAsFixed(1)),
      carbsG: double.parse((carbsG * factor).toStringAsFixed(1)),
      fatG: double.parse((fatG * factor).toStringAsFixed(1)),
      confidence: 'confirmada',
    );
  }

  static double? parseGramsFromText(String text) {
    final match = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:g|gr|gramos|ml)\b',
            caseSensitive: false)
        .firstMatch(text);
    if (match == null) return null;
    return double.tryParse(match.group(1)!.replaceAll(',', '.'));
  }

  MealItem copyWith({
    int? id,
    int? mealId,
    String? name,
    String? estimatedQuantity,
    double? grams,
    String? confidence,
    int? calories,
    double? proteinG,
    double? carbsG,
    double? fatG,
  }) {
    return MealItem(
      id: id ?? this.id,
      mealId: mealId ?? this.mealId,
      name: name ?? this.name,
      estimatedQuantity: estimatedQuantity ?? this.estimatedQuantity,
      grams: grams ?? this.grams,
      confidence: confidence ?? this.confidence,
      calories: calories ?? this.calories,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
    );
  }
}

class FrequentFood {
  const FrequentFood({
    this.id,
    required this.name,
    required this.defaultQuantity,
    this.grams,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.useCount = 1,
    required this.lastUsedAt,
  });

  final int? id;
  final String name;
  final String defaultQuantity;
  final double? grams;
  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final int useCount;
  final DateTime lastUsedAt;

  MealItem toMealItem() {
    return MealItem(
      name: name,
      estimatedQuantity: defaultQuantity,
      grams: grams,
      confidence: 'confirmada',
      calories: calories,
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
    );
  }
}

class NutritionGoals {
  const NutritionGoals({
    required this.proteinGoalG,
    required this.caloriesGoal,
    required this.carbsGoalG,
    required this.fatGoalG,
    required this.dailyStepsGoal,
  });

  final double proteinGoalG;
  final int caloriesGoal;
  final double carbsGoalG;
  final double fatGoalG;
  final int dailyStepsGoal;

  NutritionGoals copyWith({
    double? proteinGoalG,
    int? caloriesGoal,
    double? carbsGoalG,
    double? fatGoalG,
    int? dailyStepsGoal,
  }) {
    return NutritionGoals(
      proteinGoalG: proteinGoalG ?? this.proteinGoalG,
      caloriesGoal: caloriesGoal ?? this.caloriesGoal,
      carbsGoalG: carbsGoalG ?? this.carbsGoalG,
      fatGoalG: fatGoalG ?? this.fatGoalG,
      dailyStepsGoal: dailyStepsGoal ?? this.dailyStepsGoal,
    );
  }
}

class DailyNutritionSummary {
  const DailyNutritionSummary({
    required this.dateKey,
    required this.goals,
    required this.meals,
  });

  final String dateKey;
  final NutritionGoals goals;
  final List<Meal> meals;

  int get totalCalories => meals.fold(0, (sum, m) => sum + m.totalCalories);

  double get totalProteinG =>
      meals.fold(0.0, (sum, m) => sum + m.totalProteinG);

  double get totalCarbsG => meals.fold(0.0, (sum, m) => sum + m.totalCarbsG);

  double get totalFatG => meals.fold(0.0, (sum, m) => sum + m.totalFatG);

  double get remainingProteinG =>
      (goals.proteinGoalG - totalProteinG).clamp(0.0, double.infinity);

  double get proteinProgress => goals.proteinGoalG <= 0
      ? 0.0
      : (totalProteinG / goals.proteinGoalG).clamp(0.0, 1.5);
}

class AiClarificationQuestion {
  const AiClarificationQuestion({
    required this.itemId,
    required this.question,
    required this.quickOptions,
  });

  final String itemId;
  final String question;
  final List<String> quickOptions;

  factory AiClarificationQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['opciones_rapidas'];
    return AiClarificationQuestion(
      itemId: (json['id_item'] ?? '').toString(),
      question: (json['pregunta'] ?? '').toString(),
      quickOptions: rawOptions is List
          ? rawOptions.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

class AiDetectedItem {
  const AiDetectedItem({
    required this.itemId,
    required this.name,
    required this.estimatedQuantity,
    required this.confidence,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final String itemId;
  final String name;
  final String estimatedQuantity;
  final String confidence;
  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;

  bool get isUncertain =>
      confidence.toLowerCase() == 'baja' || confidence.toLowerCase() == 'media';

  factory AiDetectedItem.fromJson(Map<String, dynamic> json) {
    return AiDetectedItem(
      itemId: (json['id_item'] ?? '').toString(),
      name: (json['nombre'] ?? 'Alimento').toString(),
      estimatedQuantity: (json['cantidad_estimada'] ?? '1 porción').toString(),
      confidence: (json['confianza'] ?? 'media').toString().toLowerCase(),
      calories: _parseInt(json['calorias']),
      proteinG: _parseDouble(json['proteina_g']),
      carbsG: _parseDouble(json['carbohidratos_g']),
      fatG: _parseDouble(json['grasas_g']),
    );
  }

  MealItem toMealItem() {
    return MealItem(
      name: name,
      estimatedQuantity: estimatedQuantity,
      grams: MealItem.parseGramsFromText(estimatedQuantity),
      confidence: confidence,
      calories: calories,
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return double.tryParse(value?.toString() ?? '')?.round() ?? 0;
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return double.parse(value.toDouble().toStringAsFixed(1));
    final parsed = double.tryParse(value?.toString() ?? '') ?? 0.0;
    return double.parse(parsed.toStringAsFixed(1));
  }
}

class AiNutritionAnalysis {
  const AiNutritionAnalysis({
    this.interactionId,
    required this.needsClarification,
    required this.questions,
    required this.detectedItems,
    required this.coachFeedback,
  });

  final String? interactionId;
  final bool needsClarification;
  final List<AiClarificationQuestion> questions;
  final List<AiDetectedItem> detectedItems;
  final String coachFeedback;

  bool get shouldShowClarificationCard =>
      needsClarification ||
      questions.isNotEmpty ||
      detectedItems.any((item) => item.isUncertain);

  factory AiNutritionAnalysis.fromJson(
    Map<String, dynamic> json, {
    String? interactionId,
  }) {
    final rawQuestions = json['preguntas_aclaracion'];
    final rawItems = json['items_detectados'];

    final questions = rawQuestions is List
        ? rawQuestions
              .whereType<Map<String, dynamic>>()
              .map(AiClarificationQuestion.fromJson)
              .toList()
        : <AiClarificationQuestion>[];

    final items = rawItems is List
        ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(AiDetectedItem.fromJson)
              .toList()
        : <AiDetectedItem>[];

    return AiNutritionAnalysis(
      interactionId: interactionId,
      needsClarification: json['necesita_aclaracion'] == true,
      questions: questions,
      detectedItems: items,
      coachFeedback: (json['feedback_coach'] ?? '').toString(),
    );
  }
}
