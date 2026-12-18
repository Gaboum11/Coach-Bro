import '../../core/utils/unit_converter.dart';
import 'nutrition_models.dart';
import 'progress_models.dart';
import 'workout_models.dart';

/// Estados emocionales y poses visuales de la mascota Coach Bro.
enum CoachBroMood {
  greeting,
  hype,
  whistle,
  thumbsUp,
  nutrition,
  celebrate,
}

extension CoachBroMoodX on CoachBroMood {
  String get assetPath => switch (this) {
    CoachBroMood.greeting => 'assets/coach_bro/coach_greeting.png',
    CoachBroMood.hype => 'assets/coach_bro/coach_hype.png',
    CoachBroMood.whistle => 'assets/coach_bro/coach_whistle.png',
    CoachBroMood.thumbsUp => 'assets/coach_bro/coach_thumbsup.png',
    CoachBroMood.nutrition => 'assets/coach_bro/coach_nutrition.png',
    CoachBroMood.celebrate => 'assets/coach_bro/coach_celebrate.png',
  };
}

class CoachBroMessage {
  const CoachBroMessage({
    required this.mood,
    required this.badge,
    required this.message,
    this.title,
    this.isHighlight = false,
  });

  final CoachBroMood mood;
  final String badge;
  final String? title;
  final String message;
  final bool isHighlight;
}

/// Motor de diálogos estilo Duolingo para Coach Bro.
/// Reacciona al progreso real de entrenamiento, proteína, pasos, variantes y PRs.
class CoachBroDialogueEngine {
  const CoachBroDialogueEngine._();

  static CoachBroMessage forDashboard({
    required RoutineDay? recommendedDay,
    required bool hasActiveWorkout,
    required int activeCompletedSets,
    required int activeTotalSets,
    required DailyNutritionSummary? nutrition,
    required DailyStepsEntry? steps,
    required int tapCycle,
    int? currentHour,
  }) {
    final hour = currentHour ?? DateTime.now().hour;

    // Al tocar a Coach Bro rota tips extra de recomposición corporal
    if (tapCycle > 0) {
      final tips = _dashboardInteractiveTips(
        recommendedDay: recommendedDay,
        nutrition: nutrition,
        steps: steps,
      );
      return tips[(tapCycle - 1) % tips.length];
    }

    if (hasActiveWorkout) {
      return CoachBroMessage(
        mood: CoachBroMood.hype,
        badge: '¡SIGUES EN FUEGO!',
        title: 'Tu entreno está en curso',
        message:
            'Llevas $activeCompletedSets/$activeTotalSets series. ¡No dejes enfriar el músculo, vuelve a la sesión y remátala!',
        isHighlight: true,
      );
    }

    if (nutrition != null && nutrition.remainingProteinG <= 0) {
      return CoachBroMessage(
        mood: CoachBroMood.celebrate,
        badge: '¡META DE PROTEÍNA!',
        title: '¡Brutal, bro! ${nutrition.totalProteinG.toStringAsFixed(0)}g listos',
        message:
            'Ya clavaste tu proteína del día. Tus músculos te lo van a agradecer mientras quemas grasa.',
        isHighlight: true,
      );
    }

    if (steps != null && steps.steps >= steps.goal) {
      return CoachBroMessage(
        mood: CoachBroMood.celebrate,
        badge: '¡10K PASOS!',
        title: 'NEAT al máximo hoy',
        message:
            '¡${steps.steps} pasos completados! Así es como se acelera la recomposición corporal sin sufrir.',
        isHighlight: true,
      );
    }

    final greeting = hour < 12
        ? '¡Buenos días, máquina!'
        : hour < 19
            ? '¡Qué onda, bro!'
            : '¡Buenas noches, crack!';

    final dayLabel = recommendedDay?.title ?? 'tu rutina de hoy';
    final proteinRemaining = nutrition?.remainingProteinG ?? 180;

    if (nutrition != null && nutrition.totalProteinG == 0) {
      return CoachBroMessage(
        mood: CoachBroMood.greeting,
        badge: 'COACH BRO',
        title: greeting,
        message:
            'Hoy toca $dayLabel. Arranca con una comida alta en proteína para acercarte a tus ${nutrition.goals.proteinGoalG.toStringAsFixed(0)}g diarios.',
      );
    }

    return CoachBroMessage(
      mood: CoachBroMood.thumbsUp,
      badge: 'COACH BRO',
      title: greeting,
      message:
          'Hoy toca $dayLabel y te faltan ${proteinRemaining.toStringAsFixed(0)}g de proteína. ¡Tócame si quieres un tip extra!',
    );
  }

  static List<CoachBroMessage> _dashboardInteractiveTips({
    required RoutineDay? recommendedDay,
    required DailyNutritionSummary? nutrition,
    required DailyStepsEntry? steps,
  }) {
    final proteinLeft = nutrition?.remainingProteinG.toStringAsFixed(0) ?? '180';
    final stepsLeft = steps != null
        ? (steps.goal - steps.steps).clamp(0, steps.goal)
        : 10000;
    return [
      CoachBroMessage(
        mood: CoachBroMood.hype,
        badge: 'SOBRECARGA PROGRESIVA',
        message:
            'No necesitas subir 10 kg cada semana: 1 repetición más con buena técnica en ${recommendedDay?.title ?? "tu entreno"} ya es progreso real.',
      ),
      CoachBroMessage(
        mood: CoachBroMood.nutrition,
        badge: 'TIP DE PROTEÍNA',
        message:
            'Te faltan ${proteinLeft}g hoy. Un batido whey o 200g de pechuga te resuelven ~45-60g limpios sin disparar calorías.',
      ),
      CoachBroMessage(
        mood: CoachBroMood.whistle,
        badge: '¡PEEP! NEAT ACTIVO',
        message:
            stepsLeft > 0
                ? 'Te faltan $stepsLeft pasos para tu meta. Una caminata de 15 min después de comer ayuda a digerir y quema grasa extra.'
                : '¡Ya superaste tu meta de pasos hoy! Hidrátate bien y duerme 7-8 horas para crecer.',
      ),
    ];
  }

  static CoachBroMessage forRoutineOverview({
    required RoutineDay? recommendedDay,
    required bool hasActiveSession,
    required int tapCycle,
  }) {
    if (tapCycle > 0) {
      final tips = [
        const CoachBroMessage(
          mood: CoachBroMood.whistle,
          badge: 'GYM LLENO = CERO EXCUSAS',
          message:
              'Cada ejercicio ya trae variantes listas. Si alguien acapara la máquina, toca "Cambiar a Variante" y guarda tu marca igual.',
        ),
        const CoachBroMessage(
          mood: CoachBroMood.hype,
          badge: 'DESCANSO INTELIGENTE',
          message:
              'En básicos pesados descansa 90-120s para mover cargas reales; en aislamientos y superseries mantén 60s para el bombeo.',
        ),
      ];
      return tips[(tapCycle - 1) % tips.length];
    }

    if (hasActiveSession) {
      return const CoachBroMessage(
        mood: CoachBroMood.hype,
        badge: '¡A TERMINAR!',
        title: 'Tienes una sesión abierta',
        message:
            'Toca "Reanudar" arriba y sigue registrando tus series. Yo llevo tu cronómetro.',
        isHighlight: true,
      );
    }

    return CoachBroMessage(
      mood: CoachBroMood.greeting,
      badge: 'PLAN DE 5 DÍAS',
      title: recommendedDay != null ? 'Siguiente: ${recommendedDay.title}' : null,
      message:
          'Plan calibrado para estética en V y recomposición. Elige el día de hoy y vamos por una nueva marca.',
    );
  }

  static CoachBroMessage forActiveWorkout({
    required RoutineDay day,
    required int completedSets,
    required int totalSets,
    required bool cardioCompleted,
    String? lastSwitchedVariantName,
    required int tapCycle,
  }) {
    if (lastSwitchedVariantName != null && tapCycle == 0) {
      return CoachBroMessage(
        mood: CoachBroMood.whistle,
        badge: '¡BUEN CAMBIO!',
        title: 'Variante activada',
        message:
            'Excelente adaptación con "$lastSwitchedVariantName". Ya queda registrada exactamente así en tu historial.',
        isHighlight: true,
      );
    }

    final ratio = totalSets <= 0 ? 0.0 : completedSets / totalSets;

    if (tapCycle > 0) {
      final cues = [
        const CoachBroMessage(
          mood: CoachBroMood.hype,
          badge: 'TÉCNICA DE ORO',
          message:
              'Controla la bajada en 2-3 segundos y explota al subir. Menos ego, más hipertrofia real.',
        ),
        const CoachBroMessage(
          mood: CoachBroMood.whistle,
          badge: 'RESPIRACIÓN',
          message:
              'Toma aire profundo al core antes de bajar en ejercicios compuestos y exhala pasando el punto difícil.',
        ),
      ];
      return cues[(tapCycle - 1) % cues.length];
    }

    if (completedSets == 0) {
      return CoachBroMessage(
        mood: CoachBroMood.hype,
        badge: '¡VAMOS!',
        title: day.title,
        message:
            'Revisa tu marca anterior debajo de cada ejercicio e intenta superarla hoy. ¡Al marcar cada serie activo tu descanso!',
      );
    }

    if (ratio >= 1.0 && (day.cardioFinisher == null || cardioCompleted)) {
      return const CoachBroMessage(
        mood: CoachBroMood.celebrate,
        badge: '¡SESIÓN COMPLETA!',
        title: '¡Lo destrozaste hoy!',
        message:
            'Todas las series listas. Toca "Finalizar y Guardar" para sellar tus nuevos PRs.',
        isHighlight: true,
      );
    }

    if (ratio >= 0.8) {
      return CoachBroMessage(
        mood: CoachBroMood.hype,
        badge: 'RECTA FINAL',
        message: day.cardioFinisher != null && !cardioCompleted
            ? '¡Últimas series! No te saltes el Finisher Cardio al final: ahí se nota la definición.'
            : '¡Último empujón, bro! Mantén la técnica impecable hasta la última rep.',
        isHighlight: true,
      );
    }

    if (ratio >= 0.45) {
      return CoachBroMessage(
        mood: CoachBroMood.thumbsUp,
        badge: 'BUEN RITMO',
        message:
            'Llevas $completedSets de $totalSets series. ¡Hidratación, enfoque y a mantener la intensidad!',
      );
    }

    return CoachBroMessage(
      mood: CoachBroMood.thumbsUp,
      badge: 'CALENTANDO MOTORES',
      message:
          '$completedSets/$totalSets series completadas. Si una máquina se llena, usa "Cambiar a Variante" sin perder el foco.',
    );
  }

  static CoachBroMessage forNutrition({
    required DailyNutritionSummary summary,
    required int tapCycle,
  }) {
    if (tapCycle > 0) {
      final tips = [
        const CoachBroMessage(
          mood: CoachBroMood.nutrition,
          badge: 'MODO DETECTIVE IA',
          message:
              'Si le tomas foto a tu plato y hay algo dudoso (ej. yuca vs papa o cocción en air fryer), te preguntaré rápido para afinar tus macros.',
        ),
        const CoachBroMessage(
          mood: CoachBroMood.thumbsUp,
          badge: 'ATAJO SIN INTERNET',
          message:
              'Todo lo que confirmas pasa a Alimentos Frecuentes para volverlo a registrar en 1 toque, incluso sin Wi-Fi.',
        ),
      ];
      return tips[(tapCycle - 1) % tips.length];
    }

    if (summary.remainingProteinG <= 0) {
      return CoachBroMessage(
        mood: CoachBroMood.celebrate,
        badge: '¡PROTEÍNA CLAVADA!',
        title: '${summary.totalProteinG.toStringAsFixed(0)}g / ${summary.goals.proteinGoalG.toStringAsFixed(0)}g',
        message:
            '¡Misión cumplida en proteína! Mantén las calorías controladas y tu recuperación va a volar.',
        isHighlight: true,
      );
    }

    if (summary.meals.isEmpty) {
      return CoachBroMessage(
        mood: CoachBroMood.nutrition,
        badge: 'COACH NUTRICIONAL',
        title: '¿Qué vamos a comer hoy?',
        message:
            'Escanea tu primera comida con la cámara o escribe lo que comiste. Meta de hoy: ${summary.goals.proteinGoalG.toStringAsFixed(0)}g de proteína.',
      );
    }

    final pct = (summary.proteinProgress * 100).clamp(0, 100).round();
    return CoachBroMessage(
      mood: pct >= 60 ? CoachBroMood.thumbsUp : CoachBroMood.nutrition,
      badge: '$pct% DE TU PROTEÍNA',
      message:
          'Llevas ${summary.totalProteinG.toStringAsFixed(0)}g y te faltan ${summary.remainingProteinG.toStringAsFixed(0)}g. ¡Vamos a cerrar ese objetivo limpio!',
    );
  }

  static CoachBroMessage forProgress({
    required List<BodyWeightEntry> weights,
    required DailyStepsEntry? steps,
    required List<PersonalRecord> prs,
    required WeightUnit unit,
    required int tapCycle,
  }) {
    if (tapCycle > 0) {
      final tips = [
        const CoachBroMessage(
          mood: CoachBroMood.thumbsUp,
          badge: 'PESAJE INTELIGENTE',
          message:
              'Pésate siempre en ayunas y mira la tendencia semanal, no el cambio de un solo día.',
        ),
        const CoachBroMessage(
          mood: CoachBroMood.hype,
          badge: 'FUERZA EN DÉFICIT',
          message:
              'Si mantienes o subes tus PRs mientras baja tu cintura, estás logrando una recomposición corporal de libro.',
        ),
      ];
      return tips[(tapCycle - 1) % tips.length];
    }

    if (prs.isNotEmpty) {
      final top = prs.first;
      final est1Rm = UnitConverter.convert(
        top.estimated1RmKg,
        WeightUnit.kg,
        unit,
      ).toStringAsFixed(1);
      return CoachBroMessage(
        mood: CoachBroMood.celebrate,
        badge: 'TU MEJOR MARCA',
        title: 'PR líder: ${top.exerciseName}',
        message:
            'Tu 1RM estimado ya está en $est1Rm ${unit.label}. ¡Sigue empujando semana a semana!',
        isHighlight: true,
      );
    }

    if (weights.length >= 2) {
      final diffKg = weights.last.weightKg - weights.first.weightKg;
      final diffDisplay = UnitConverter.convert(
        diffKg.abs(),
        WeightUnit.kg,
        unit,
      ).toStringAsFixed(1);
      if (diffKg < -0.1) {
        return CoachBroMessage(
          mood: CoachBroMood.celebrate,
          badge: 'TENDENCIA POSITIVA',
          message:
              'Bajaste $diffDisplay ${unit.label} desde tu primer registro. ¡Excelente recomposición!',
          isHighlight: true,
        );
      }
    }

    final currentSteps = steps?.steps ?? 0;
    return CoachBroMessage(
      mood: CoachBroMood.greeting,
      badge: 'TU EVOLUCIÓN',
      message:
          'Registra tu peso semanal, completa tus entrenos para desbloquear PRs y suma pasos hoy (llevas $currentSteps).',
    );
  }
}
