import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrat_tracker/core/theme/app_theme.dart';
import 'package:gymrat_tracker/domain/models/coach_bro_models.dart';
import 'package:gymrat_tracker/domain/models/nutrition_models.dart';
import 'package:gymrat_tracker/domain/models/workout_models.dart';
import 'package:gymrat_tracker/presentation/widgets/coach_bro_banner.dart';
import 'package:gymrat_tracker/presentation/widgets/coach_bro_celebration_dialog.dart';
import 'package:gymrat_tracker/presentation/widgets/coach_bro_welcome_sheet.dart';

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

  testWidgets('CoachBroWelcomeSheet steps through all 3 onboarding cards', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(body: CoachBroWelcomeSheet()),
      ),
    );

    expect(find.text('¡Qué onda! Soy Coach Bro'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();

    expect(find.text('Entreno 100% Offline + Variantes'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();

    expect(find.text('Escáner de Comidas con IA'), findsOneWidget);
    expect(find.text('¡A darle, Coach Bro!'), findsOneWidget);
  });

  testWidgets('CoachBroCelebrationDialog displays workout summary', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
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
}
