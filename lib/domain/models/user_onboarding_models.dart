import '../../data/database/routine_seed_data.dart';
import '../../data/database/routine_templates.dart';
import 'nutrition_models.dart';

enum UserSex { male, female }

extension UserSexX on UserSex {
  String get label => switch (this) {
    UserSex.male => 'Hombre',
    UserSex.female => 'Mujer',
  };
}

enum FitnessGoal { recomp, cut, bulk }

extension FitnessGoalX on FitnessGoal {
  String get label => switch (this) {
    FitnessGoal.recomp => 'Recomposición',
    FitnessGoal.cut => 'Definición',
    FitnessGoal.bulk => 'Volumen limpio',
  };

  String get subtitle => switch (this) {
    FitnessGoal.recomp => 'Perder grasa y ganar músculo a la vez',
    FitnessGoal.cut => 'Bajar % de grasa protegiendo tu fuerza',
    FitnessGoal.bulk => 'Superávit controlado para máxima hipertrofia',
  };

  int get dailyStepsGoal => switch (this) {
    FitnessGoal.recomp => 10000,
    FitnessGoal.cut => 11000,
    FitnessGoal.bulk => 8000,
  };
}

/// Equipo/máquinas del gimnasio con ilustración real Nano Banana 3
/// para que el usuario identifique visualmente qué tiene disponible.
enum GymEquipment {
  barbellBench,
  dumbbells,
  cables,
  peckDeck,
  legPress,
  legMachines,
  dipStation,
  abWheel,
}

extension GymEquipmentX on GymEquipment {
  String get label => switch (this) {
    GymEquipment.barbellBench => 'Barra y Banco',
    GymEquipment.dumbbells => 'Mancuernas',
    GymEquipment.cables => 'Poleas / Cables',
    GymEquipment.peckDeck => 'Peck Deck',
    GymEquipment.legPress => 'Prensa de Piernas',
    GymEquipment.legMachines => 'Máquinas Pierna',
    GymEquipment.dipStation => 'Paralelas / Fondos',
    GymEquipment.abWheel => 'Core / Rueda',
  };

  String get subtitle => switch (this) {
    GymEquipment.barbellBench => 'Press, sentadilla, remo',
    GymEquipment.dumbbells => 'Peso libre versátil',
    GymEquipment.cables => 'Jalón, tríceps, face pull',
    GymEquipment.peckDeck => 'Aperturas y deltoides',
    GymEquipment.legPress => 'Prensa 45° / hack',
    GymEquipment.legMachines => 'Extensión y curl femoral',
    GymEquipment.dipStation => 'Fondos y elevaciones',
    GymEquipment.abWheel => 'Rueda abdominal / colgado',
  };

  String get assetPath => switch (this) {
    GymEquipment.barbellBench => 'assets/coach_bro/exercises/ex_bench_press.png',
    GymEquipment.dumbbells => 'assets/coach_bro/exercises/ex_incline_press.png',
    GymEquipment.cables => 'assets/coach_bro/exercises/ex_lat_pulldown.png',
    GymEquipment.peckDeck => 'assets/coach_bro/exercises/ex_peck_deck.png',
    GymEquipment.legPress => 'assets/coach_bro/exercises/ex_leg_press.png',
    GymEquipment.legMachines =>
      'assets/coach_bro/exercises/ex_leg_extension.png',
    GymEquipment.dipStation => 'assets/coach_bro/exercises/ex_dips.png',
    GymEquipment.abWheel => 'assets/coach_bro/exercises/ex_core_circuit.png',
  };
}

/// Nivel de actividad diaria para calcular el TDEE (Mantenimiento).
enum DailyActivityLevel { sedentary, light, moderate, high }

extension DailyActivityLevelX on DailyActivityLevel {
  String get label => switch (this) {
    DailyActivityLevel.sedentary => 'Sedentario',
    DailyActivityLevel.light => 'Ligero',
    DailyActivityLevel.moderate => 'Moderado',
    DailyActivityLevel.high => 'Alto',
  };

  String get subtitle => switch (this) {
    DailyActivityLevel.sedentary => 'Poco ejercicio (×1.2)',
    DailyActivityLevel.light => '1–3 días/sem (×1.375)',
    DailyActivityLevel.moderate => '3–5 días/sem (×1.55)',
    DailyActivityLevel.high => '6–7 días / muy activo (×1.725)',
  };

  /// Multiplicadores estándar de Mifflin-St Jeor.
  double get activityFactor => switch (this) {
    DailyActivityLevel.sedentary => 1.2,
    DailyActivityLevel.light => 1.375,
    DailyActivityLevel.moderate => 1.55,
    DailyActivityLevel.high => 1.725,
  };

  static DailyActivityLevel fromStorage(String? raw) {
    return switch (raw) {
      'sedentary' => DailyActivityLevel.sedentary,
      'light' => DailyActivityLevel.light,
      'moderate' || 'active' => DailyActivityLevel.moderate,
      'high' || 'veryActive' => DailyActivityLevel.high,
      _ => DailyActivityLevel.light,
    };
  }
}

class NutritionPlanResult {
  const NutritionPlanResult({
    required this.bmr,
    required this.isCustomBmr,
    required this.tdee,
    required this.calorieDelta,
    required this.estimatedWeeklyChangeKg,
    required this.healthyMinWeeklyLossKg,
    required this.healthyMaxWeeklyLossKg,
    required this.goals,
    required this.coachSummary,
  });

  final int bmr;
  final bool isCustomBmr;
  final int tdee;
  final int calorieDelta;

  /// Cambio semanal estimado en kg usando la regla de 7,700 kcal = 1 kg de grasa.
  final double estimatedWeeklyChangeKg;
  final double healthyMinWeeklyLossKg;
  final double healthyMaxWeeklyLossKg;
  final NutritionGoals goals;
  final String coachSummary;
}

/// Calculadora nutricional en 3 pasos (Mifflin-St Jeor + TDEE + Déficit 300-500 kcal
/// + proyección de pérdida semanal con regla de 7,700 kcal/kg).
class NutritionPlanCalculator {
  const NutritionPlanCalculator._();

  static NutritionPlanResult calculate({
    required int age,
    required double heightCm,
    required double weightKg,
    required UserSex sex,
    required int daysPerWeek,
    required FitnessGoal goal,
    DailyActivityLevel activityLevel = DailyActivityLevel.light,
    int? customBmr,
    int deficitKcal = 500,
  }) {
    final safeAge = age.clamp(14, 85);
    final safeHeight = heightCm.clamp(130.0, 225.0);
    final safeWeight = weightKg.clamp(40.0, 200.0);
    final safeDeficit = deficitKcal.clamp(250, 700);

    // Paso 1: Tasa Metabólica Basal (TMB — Mifflin-St Jeor o TMB manual medida).
    final formulaBmr =
        ((10.0 * safeWeight) +
                (6.25 * safeHeight) -
                (5.0 * safeAge) +
                (sex == UserSex.male ? 5.0 : -161.0))
            .round();
    final hasCustomBmr = customBmr != null && customBmr >= 900 && customBmr <= 4000;
    final bmr = hasCustomBmr ? customBmr : formulaBmr;

    // Paso 2: Mantenimiento (TDEE) = TMB × factor de actividad.
    final tdee = (bmr * activityLevel.activityFactor).round();

    // Paso 3: Aplicar déficit moderado (300-500 kcal) o superávit limpio (+300 kcal).
    final rawTarget = switch (goal) {
      FitnessGoal.recomp => tdee - safeDeficit.clamp(300, 500),
      FitnessGoal.cut => tdee - safeDeficit,
      FitnessGoal.bulk => tdee + 300,
    };
    final minSafeCalories = sex == UserSex.male ? 1500 : 1250;
    final caloriesGoal = rawTarget.clamp(minSafeCalories, 4500);
    final actualDelta = caloriesGoal - tdee;

    // Proyección semanal (1 kg grasa ≈ 7,700 kcal) y ritmo saludable (0.5%-1.0%/sem).
    final estimatedWeeklyChangeKg = (actualDelta * 7.0) / 7700.0;
    final healthyMinWeeklyLossKg = safeWeight * 0.005;
    final healthyMaxWeeklyLossKg = safeWeight * 0.01;

    // Proteína objetivo: 1.6–2.0 g/kg para proteger masa muscular.
    final proteinMultiplier = switch (goal) {
      FitnessGoal.recomp => 1.9,
      FitnessGoal.cut => 2.0,
      FitnessGoal.bulk => 1.75,
    };
    final proteinGoalG = (safeWeight * proteinMultiplier)
        .clamp(90.0, 220.0)
        .roundToDouble();

    var fatGoalG = (safeWeight * 0.75).clamp(45.0, 95.0).roundToDouble();
    var remainingKcal =
        caloriesGoal - (proteinGoalG * 4.0) - (fatGoalG * 9.0);

    if (remainingKcal < 240) {
      fatGoalG = (safeWeight * 0.6).clamp(40.0, 75.0).roundToDouble();
      remainingKcal = caloriesGoal - (proteinGoalG * 4.0) - (fatGoalG * 9.0);
    }

    final carbsGoalG = (remainingKcal / 4.0)
        .clamp(50.0, 600.0)
        .roundToDouble();

    final goals = NutritionGoals(
      proteinGoalG: proteinGoalG,
      caloriesGoal: caloriesGoal,
      carbsGoalG: carbsGoalG,
      fatGoalG: fatGoalG,
      dailyStepsGoal: goal.dailyStepsGoal,
    );

    final deltaLabel = actualDelta >= 0 ? '+$actualDelta' : '$actualDelta';
    final weeklyAbs = estimatedWeeklyChangeKg.abs().toStringAsFixed(2);
    final coachSummary = switch (goal) {
      FitnessGoal.recomp =>
        'TMB $bmr kcal → Mantenimiento $tdee kcal ($deltaLabel kcal/día). Ritmo estimado: ~$weeklyAbs kg/sem con ${proteinGoalG.toInt()}g de proteína.',
      FitnessGoal.cut =>
        'TMB $bmr kcal → Mantenimiento $tdee kcal ($deltaLabel kcal/día). Bajarás ~$weeklyAbs kg/sem protegiendo tu músculo.',
      FitnessGoal.bulk =>
        'TMB $bmr kcal → Mantenimiento $tdee kcal ($deltaLabel kcal/día). Superávit limpio de ~$weeklyAbs kg/sem para hipertrofia.',
    };

    return NutritionPlanResult(
      bmr: bmr,
      isCustomBmr: hasCustomBmr,
      tdee: tdee,
      calorieDelta: actualDelta,
      estimatedWeeklyChangeKg: estimatedWeeklyChangeKg,
      healthyMinWeeklyLossKg: healthyMinWeeklyLossKg,
      healthyMaxWeeklyLossKg: healthyMaxWeeklyLossKg,
      goals: goals,
      coachSummary: coachSummary,
    );
  }
}

class PersonalizedRoutineResult {
  const PersonalizedRoutineResult({
    required this.template,
    required this.baseTemplateName,
    required this.adaptedExercisesCount,
    required this.summaryNote,
  });

  final RoutineTemplate template;
  final String baseTemplateName;
  final int adaptedExercisesCount;
  final String summaryNote;
}

/// Diseña y adapta automáticamente la rutina ideal según días disponibles,
/// objetivo y máquinas/equipo que el usuario marcó en el tutorial.
class PersonalizedRoutineBuilder {
  const PersonalizedRoutineBuilder._();

  static PersonalizedRoutineResult build({
    required int daysPerWeek,
    required FitnessGoal goal,
    required Set<GymEquipment> availableEquipment,
    String? customTemplateId,
  }) {
    final baseId = _selectBaseTemplateId(daysPerWeek: daysPerWeek, goal: goal);
    final baseTemplate = routineTemplateById(baseId);
    final equipment = availableEquipment.isEmpty
        ? {GymEquipment.dumbbells}
        : availableEquipment;

    var adaptedCount = 0;
    final adaptedDays = <SeedRoutineDay>[];

    for (final day in baseTemplate.days) {
      final adaptedExercises = <SeedRoutineExercise>[];
      for (final ex in day.exercises) {
        final requiredEquip = inferEquipment(ex.name);
        if (requiredEquip == null || equipment.contains(requiredEquip)) {
          adaptedExercises.add(ex);
          continue;
        }

        // Busca una variante compatible con el equipo seleccionado.
        SeedExerciseVariant? matchingVariant;
        for (final variant in ex.variants) {
          final vEquip = inferEquipment(variant.name);
          if (vEquip == null || equipment.contains(vEquip)) {
            matchingVariant = variant;
            break;
          }
        }

        adaptedCount++;
        if (matchingVariant != null) {
          final remainingVariants = <SeedExerciseVariant>[
            SeedExerciseVariant(
              name: ex.name,
              notes: 'Alternativa si dispones de la máquina original.',
            ),
            ...ex.variants.where((v) => v.name != matchingVariant!.name),
          ];
          adaptedExercises.add(
            SeedRoutineExercise(
              name: matchingVariant.name,
              targetSets: ex.targetSets,
              targetReps: ex.targetReps,
              restSeconds: ex.restSeconds,
              technicalNotes:
                  'Adaptado a tu equipo disponible. ${ex.technicalNotes ?? ''}'
                      .trim(),
              isSuperset: ex.isSuperset,
              isDropSetLast: ex.isDropSetLast,
              variants: remainingVariants,
            ),
          );
        } else {
          final fallbackName = _fallbackExerciseName(ex.name, equipment);
          adaptedExercises.add(
            SeedRoutineExercise(
              name: fallbackName,
              targetSets: ex.targetSets,
              targetReps: ex.targetReps,
              restSeconds: ex.restSeconds,
              technicalNotes:
                  'Sustituido automáticamente según tu equipo disponible.',
              isSuperset: ex.isSuperset,
              isDropSetLast: ex.isDropSetLast,
              variants: [
                SeedExerciseVariant(
                  name: ex.name,
                  notes: 'Ejercicio original del plan.',
                ),
                ...ex.variants,
              ],
            ),
          );
        }
      }

      adaptedDays.add(
        SeedRoutineDay(
          dayNumber: day.dayNumber,
          title: day.title,
          focus: day.focus,
          cardioFinisher: day.cardioFinisher,
          exercises: adaptedExercises,
        ),
      );
    }

    final templateId =
        customTemplateId ??
        (adaptedCount == 0
            ? baseTemplate.id
            : 'custom_${baseTemplate.id}_${DateTime.now().millisecondsSinceEpoch}');

    final customName = adaptedCount == 0
        ? baseTemplate.name
        : '${baseTemplate.name} (Tu Equipo)';

    final template = RoutineTemplate(
      id: templateId,
      name: customName,
      shortTag: '${baseTemplate.daysPerWeek} días · ${goal.label}',
      daysPerWeek: baseTemplate.daysPerWeek,
      goalSummary:
          'Plan de ${goal.label.toLowerCase()} diseñado para tu equipo (${equipment.length}/8 equipos).',
      idealFor: baseTemplate.idealFor,
      days: adaptedDays,
    );

    final summaryNote = adaptedCount == 0
        ? 'Tienes todo el equipo necesario para ejecutar ${baseTemplate.name} tal cual.'
        : 'Adapté $adaptedCount ${adaptedCount == 1 ? 'ejercicio' : 'ejercicios'} automáticamente a las máquinas que marcaste.';

    return PersonalizedRoutineResult(
      template: template,
      baseTemplateName: baseTemplate.name,
      adaptedExercisesCount: adaptedCount,
      summaryNote: summaryNote,
    );
  }

  static String _selectBaseTemplateId({
    required int daysPerWeek,
    required FitnessGoal goal,
  }) {
    if (daysPerWeek >= 5) return 'recomp_5d';
    if (daysPerWeek == 4) return 'upper_lower_4d';
    return goal == FitnessGoal.bulk ? 'ppl_3d' : 'fullbody_3d';
  }

  /// Clasifica qué máquina/equipo principal requiere un ejercicio o variante.
  static GymEquipment? inferEquipment(String exerciseName) {
    final lower = exerciseName.toLowerCase();
    if (lower.contains('peck deck') || lower.contains('aperturas en peck')) {
      return GymEquipment.peckDeck;
    }
    if (lower.contains('prensa')) {
      return GymEquipment.legPress;
    }
    if (lower.contains('extensiones cuádriceps') ||
        lower.contains('extensión de cuádriceps') ||
        lower.contains('curl femoral') ||
        lower.contains('máquina de gemelos') ||
        lower.contains('multipower') ||
        lower.contains('smith') ||
        lower.contains('máquina')) {
      return GymEquipment.legMachines;
    }
    if (lower.contains('fondos')) {
      return GymEquipment.dipStation;
    }
    if (lower.contains('polea') ||
        lower.contains('jalón') ||
        lower.contains('face pull') ||
        lower.contains('pull-over en polea') ||
        lower.contains('remo sentado')) {
      return GymEquipment.cables;
    }
    if (lower.contains('rueda abdominal') || lower.contains('colgado')) {
      return GymEquipment.abWheel;
    }
    if (lower.contains('mancuerna') ||
        lower.contains('copa') ||
        lower.contains('goblet') ||
        lower.contains('búlgara') ||
        lower.contains('zancada') ||
        lower.contains('laterales')) {
      return GymEquipment.dumbbells;
    }
    if (lower.contains('barra') ||
        lower.contains('banca') ||
        lower.contains('sentadilla') ||
        lower.contains('peso muerto') ||
        lower.contains('militar')) {
      return GymEquipment.barbellBench;
    }
    return null;
  }

  static String _fallbackExerciseName(
    String originalName,
    Set<GymEquipment> equipment,
  ) {
    final lower = originalName.toLowerCase();
    final hasDumbbells = equipment.contains(GymEquipment.dumbbells);

    if (lower.contains('prensa') ||
        lower.contains('sentadilla') ||
        lower.contains('cuádriceps')) {
      return hasDumbbells
          ? 'Sentadilla Búlgara con mancuernas'
          : 'Zancadas alternas con peso corporal';
    }
    if (lower.contains('femoral') || lower.contains('peso muerto')) {
      return hasDumbbells
          ? 'Peso Muerto Rumano con mancuernas'
          : 'Puente de glúteo unilateral controlado';
    }
    if (lower.contains('peck deck') ||
        lower.contains('banca') ||
        lower.contains('fondos') ||
        lower.contains('pecho')) {
      return hasDumbbells
          ? 'Press con Mancuernas en banco o suelo'
          : 'Flexiones controladas con pausa';
    }
    if (lower.contains('jalón') ||
        lower.contains('remo') ||
        lower.contains('pull-over')) {
      return hasDumbbells
          ? 'Remo con Mancuerna a una mano'
          : 'Remo invertido o Superman isométrico';
    }
    if (lower.contains('tríceps') || lower.contains('curl')) {
      return hasDumbbells
          ? 'Superserie: Curl Martillo + Copa Tríceps con mancuerna'
          : 'Flexiones diamante + Curl isométrico';
    }
    if (lower.contains('core') || lower.contains('rueda')) {
      return 'Circuito Core en suelo (Plancha 60s + Crunch bicicleta + Dead Bug)';
    }
    return hasDumbbells
        ? 'Elevaciones Laterales con Mancuernas'
        : 'Flexiones pike para hombros';
  }
}

class UserOnboardingResult {
  const UserOnboardingResult({
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.sex,
    required this.daysPerWeek,
    required this.activityLevel,
    required this.goal,
    required this.availableEquipment,
    required this.nutritionPlan,
    required this.routineResult,
    required this.selectedTodayDayNumber,
  });

  final int age;
  final double heightCm;
  final double weightKg;
  final UserSex sex;
  final int daysPerWeek;
  final DailyActivityLevel activityLevel;
  final FitnessGoal goal;
  final Set<GymEquipment> availableEquipment;
  final NutritionPlanResult nutritionPlan;
  final PersonalizedRoutineResult routineResult;
  final int selectedTodayDayNumber;
}
