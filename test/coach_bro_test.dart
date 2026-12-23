import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrat_tracker/core/theme/app_theme.dart';
import 'package:gymrat_tracker/data/services/app_update_service.dart';
import 'package:gymrat_tracker/domain/models/coach_bro_models.dart';
import 'package:gymrat_tracker/domain/models/nutrition_models.dart';
import 'package:gymrat_tracker/domain/models/user_onboarding_models.dart';
import 'package:gymrat_tracker/domain/models/workout_models.dart';
import 'package:gymrat_tracker/presentation/features/workout/widgets/variant_selector_sheet.dart';
import 'package:gymrat_tracker/presentation/widgets/coach_bro_banner.dart';
import 'package:gymrat_tracker/presentation/widgets/coach_bro_celebration_dialog.dart';
import 'package:gymrat_tracker/presentation/widgets/coach_bro_welcome_sheet.dart';
import 'package:gymrat_tracker/presentation/widgets/gymbro_checkin_modal.dart';
import 'package:gymrat_tracker/presentation/widgets/gymbro_exercise_modal.dart';

void main() {
  test('CoachBroDialogueEngine celebrates when daily protein goal is met', () {
    const goals = NutritionGoals(
      proteinGoalG: 180,
      caloriesGoal: 2350,
      carbsGoalG: 230,
      fatGoalG: 75,
      dailyStepsGoal: 10000,
    );
    final summary = DailyNutritionSummary(
      dateKey: '2026-12-18',
      goals: goals,
      meals: [
        Meal(
          dateKey: '2026-12-18',
          mealType: MealType.lunch,
          loggedAt: DateTime(2026, 12, 18, 13),
          items: const [
            MealItem(
              name: 'Pechuga de pollo',
              estimatedQuantity: '600 g',
              calories: 990,
              proteinG: 185,
              carbsG: 0,
              fatG: 18,
            ),
          ],
        ),
      ],
    );

    final msg = CoachBroDialogueEngine.forNutrition(
      summary: summary,
      tapCycle: 0,
    );
    expect(msg.mood, CoachBroMood.celebrate);
    expect(msg.badge, contains('PROTEÍNA'));
  });

  test('CoachBroDialogueEngine reacts immediately to machine variant switch', () {
    const day = RoutineDay(
      id: 1,
      dayNumber: 1,
      title: 'Día 1: Pecho y Tríceps',
      focus: 'Empuje',
    );

    final msg = CoachBroDialogueEngine.forActiveWorkout(
      day: day,
      completedSets: 2,
      totalSets: 17,
      cardioCompleted: false,
      lastSwitchedVariantName: 'Press en multipower (Smith)',
      tapCycle: 0,
    );

    expect(msg.mood, CoachBroMood.whistle);
    expect(msg.message, contains('Press en multipower (Smith)'));
  });

  testWidgets('CoachBroBanner renders speech bubble and reacts to tap', (
    WidgetTester tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: CoachBroBanner(
            coachMessage: const CoachBroMessage(
              mood: CoachBroMood.greeting,
              badge: 'COACH BRO',
              title: '¡Qué onda, bro!',
              message: 'Hoy toca Día 1: Pecho y Tríceps.',
            ),
            onPoke: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('COACH BRO'), findsOneWidget);
    expect(find.text('¡Qué onda, bro!'), findsOneWidget);
    expect(find.text('Hoy toca Día 1: Pecho y Tríceps.'), findsOneWidget);

    await tester.tap(find.byType(CoachBroAvatar));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets(
    'CoachBroWelcomeSheet steps through all 5 personalized onboarding steps',
    (WidgetTester tester) async {
      UserOnboardingResult? completedResult;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: CoachBroWelcomeSheet(
                initialWeightKg: 94,
                onCompletePlan: (res) async {
                  completedResult = res;
                },
              ),
            ),
          ),
        ),
      );

      // Paso 1: Bienvenida
      expect(find.text('¡Hola! Soy GymBro'), findsOneWidget);
      await tester.tap(find.text('Diseñar mi plan'));
      await tester.pumpAndSettle();

      // Paso 2: Datos biométricos
      expect(find.text('Cuéntame sobre ti'), findsOneWidget);
      await tester.tap(find.text('4 días'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Calcular mis macros'));
      await tester.tap(find.text('Calcular mis macros'));
      await tester.pumpAndSettle();

      // Paso 3: Objetivo + Macros en vivo
      expect(find.text('Tu objetivo y macros'), findsOneWidget);
      expect(find.text('TU PLAN NUTRICIONAL DIARIO'), findsOneWidget);
      await tester.tap(find.text('Elegir mis máquinas'));
      await tester.pumpAndSettle();

      // Paso 4: Selección visual de máquinas
      expect(find.text('¿Qué máquinas tienes?'), findsOneWidget);
      await tester.tap(find.text('Solo mancuernas'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Generar mi rutina'));
      await tester.tap(find.text('Generar mi rutina'));
      await tester.pumpAndSettle();

      // Paso 5: Plan listo + sincronización
      expect(find.text('¡Tu plan está listo!'), findsOneWidget);
      await tester.ensureVisible(find.text('¡Activar mi plan!'));
      await tester.tap(find.text('¡Activar mi plan!'));
      await tester.pumpAndSettle();

      expect(completedResult, isNotNull);
      expect(completedResult!.daysPerWeek, 4);
      expect(completedResult!.routineResult.template.daysPerWeek, 4);
      expect(completedResult!.routineResult.adaptedExercisesCount, greaterThan(0));
      expect(completedResult!.nutritionPlan.goals.proteinGoalG, greaterThan(150));
    },
  );

  test(
    'NutritionPlanCalculator follows 3-step Mifflin-St Jeor + 7700 kcal/kg pace',
    () {
      // Hombre 26 años, 94 kg, 175 cm, actividad moderada (x1.55), déficit -500:
      // TMB = 1909 kcal, TDEE = 2959 kcal, Meta = 2459 kcal, Ritmo ≈ -0.45 kg/sem
      final plan = NutritionPlanCalculator.calculate(
        age: 26,
        heightCm: 175,
        weightKg: 94,
        sex: UserSex.male,
        daysPerWeek: 5,
        goal: FitnessGoal.recomp,
        activityLevel: DailyActivityLevel.moderate,
        deficitKcal: 500,
      );
      expect(plan.bmr, 1909);
      expect(plan.tdee, 2959);
      expect(plan.goals.caloriesGoal, 2459);
      expect(plan.calorieDelta, -500);
      expect(plan.estimatedWeeklyChangeKg, closeTo(-0.45, 0.02));

      // TMB manual personalizada (ej. 1800 kcal medidas en báscula inteligente)
      final custom = NutritionPlanCalculator.calculate(
        age: 26,
        heightCm: 175,
        weightKg: 94,
        sex: UserSex.male,
        daysPerWeek: 5,
        goal: FitnessGoal.cut,
        activityLevel: DailyActivityLevel.light,
        customBmr: 1800,
        deficitKcal: 400,
      );
      expect(custom.bmr, 1800);
      expect(custom.isCustomBmr, isTrue);
      expect(custom.tdee, 2475);
      expect(custom.goals.caloriesGoal, 2075);

      final macroKcal =
          (custom.goals.proteinGoalG * 4) +
          (custom.goals.carbsGoalG * 4) +
          (custom.goals.fatGoalG * 9);
      expect((macroKcal - custom.goals.caloriesGoal).abs(), lessThan(40));
    },
  );

  test('AppUpdateService compares semantic versions and parses GitHub release', () {
    expect(AppUpdateService.isVersionNewer('v1.2.0', '1.1.0'), isTrue);
    expect(AppUpdateService.isVersionNewer('v1.1.1', '1.1.0'), isTrue);
    expect(AppUpdateService.isVersionNewer('v1.1.0', '1.1.0'), isFalse);
    expect(AppUpdateService.isVersionNewer('v1.0.9', '1.1.0'), isFalse);

    final parsed = AppUpdateService.parseLatestReleaseJson(
      {
        'tag_name': 'v1.2.0',
        'name': 'GymRat Tracker v1.2.0',
        'body': '- Auto-actualizador listo',
        'assets': [
          {
            'name': 'GymRat-Tracker-v1.2.0.apk',
            'browser_download_url':
                'https://github.com/Gaboum11/Coach-Bro/releases/download/v1.2.0/GymRat-Tracker-v1.2.0.apk',
            'size': 67200000,
          },
        ],
      },
      currentVersion: '1.1.0',
    );
    expect(parsed, isNotNull);
    expect(parsed!.hasUpdate, isTrue);
    expect(parsed.latestVersion, '1.2.0');
    expect(parsed.formattedSize, '64.1 MB');
  });

  testWidgets('CoachBroCelebrationDialog displays workout summary', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: CoachBroCelebrationDialog(
            routineTitle: 'Día 1: Pecho y Tríceps',
            completedSets: 17,
            totalSets: 17,
            cardioCompleted: true,
          ),
        ),
      ),
    );

    expect(find.text('¡Bestial, bro!'), findsOneWidget);
    expect(find.text('17/17 series'), findsOneWidget);
    expect(find.text('Cardio ✓'), findsOneWidget);
  });

  test('CoachBroExerciseArt maps all routine exercise categories accurately', () {
    expect(
      CoachBroExerciseArt.assetForExercise('Press de Banca (Barra/Mancuernas)'),
      'assets/coach_bro/exercises/ex_bench_press.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Press Inclinado con Mancuernas'),
      'assets/coach_bro/exercises/ex_incline_press.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Fondos en Paralelas (o máquina)'),
      'assets/coach_bro/exercises/ex_dips.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Aperturas en Peck Deck / Polea'),
      'assets/coach_bro/exercises/ex_peck_deck.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Jalón al Pecho (agarre ancho)'),
      'assets/coach_bro/exercises/ex_lat_pulldown.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Remo con Barra o Remo Inclinado'),
      'assets/coach_bro/exercises/ex_barbell_row.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Remo con Mancuerna a una mano'),
      'assets/coach_bro/exercises/ex_dumbbell_row.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Curl de Bíceps con Barra Z'),
      'assets/coach_bro/exercises/ex_bicep_curl.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Sentadilla Copa (Goblet)'),
      'assets/coach_bro/exercises/ex_goblet_squat.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Peso Muerto Rumano'),
      'assets/coach_bro/exercises/ex_rdl.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Press Militar (barra o mancuernas)'),
      'assets/coach_bro/exercises/ex_military_press.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Circuito Core (3 vueltas): Plancha'),
      'assets/coach_bro/exercises/ex_core_circuit.png',
    );
  });

  testWidgets('GymBroCheckInModal reacts to user vibe selection', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: GymBroCheckInModal(
              remainingProteinG: 120,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Con toda la energía'), findsOneWidget);

    await tester.tap(find.text('Gym lleno hoy'));
    await tester.pumpAndSettle();

    expect(find.text('Ver Rutina y Variantes'), findsOneWidget);
  });

  testWidgets('GymBroExerciseModal renders technique cue and exercise title', (
    WidgetTester tester,
  ) async {
    const exercise = RoutineExercise(
      id: 1,
      routineDayId: 1,
      orderIndex: 0,
      name: 'Press de Banca (Barra/Mancuernas)',
      targetSets: 4,
      targetReps: '8-10',
      restSeconds: 120,
      technicalNotes: 'Controla la bajada 2 segundos.',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: GymBroExerciseModal(exercise: exercise),
          ),
        ),
      ),
    );

    expect(find.text('Press de Banca (Barra/Mancuernas)'), findsOneWidget);
    expect(find.text('Técnica clave'), findsOneWidget);
    expect(find.text('Controla la bajada 2 segundos.'), findsOneWidget);
  });

  test('CoachBroExerciseArt maps exercise variants accurately', () {
    expect(
      CoachBroExerciseArt.assetForExercise('Sentadilla Copa (Goblet) o Búlgara'),
      'assets/coach_bro/exercises/ex_goblet_squat.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Sentadilla Búlgara con mancuernas'),
      'assets/coach_bro/exercises/ex_lunges.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise(
        'Sentadilla Sissy (talones elevados) + Curl femoral con mancuerna entre pies',
      ),
      'assets/coach_bro/exercises/ex_leg_extension.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Gemelos en prensa de piernas'),
      'assets/coach_bro/exercises/ex_calf_raise.png',
    );
    expect(
      CoachBroExerciseArt.assetForExercise('Peck Deck invertido'),
      'assets/coach_bro/exercises/ex_face_pull.png',
    );
  });

  testWidgets('VariantSelectorSheet renders illustrations for primary and variants', (
    WidgetTester tester,
  ) async {
    const variant1 = ExerciseVariant(
      id: 10,
      routineExerciseId: 3,
      name: 'Sentadilla Búlgara con mancuernas',
      notes: 'Torso erguido para cuádriceps.',
    );
    const exercise = RoutineExercise(
      id: 3,
      routineDayId: 3,
      orderIndex: 1,
      name: 'Prensa de Piernas',
      targetSets: 4,
      targetReps: '12',
      restSeconds: 90,
      variants: [variant1],
    );

    ExerciseVariant? chosen;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: VariantSelectorSheet(
            exercise: exercise,
            selectedVariant: null,
            onSelected: (v) => chosen = v,
          ),
        ),
      ),
    );

    expect(find.text('Prensa de Piernas'), findsOneWidget);
    expect(find.text('Sentadilla Búlgara con mancuernas'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(2));

    await tester.tap(find.text('Sentadilla Búlgara con mancuernas'));
    await tester.pumpAndSettle();
    expect(chosen?.id, variant1.id);
  });
}
