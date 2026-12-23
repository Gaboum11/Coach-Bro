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

/// Mapea cada ejercicio y variante de la rutina 1 a 1 a su ilustración única
/// generada con Nano Banana 3 (23 ejercicios distintos, sin repeticiones).
class CoachBroExerciseArt {
  const CoachBroExerciseArt._();

  static String assetForExercise(String exerciseName) {
    final n = exerciseName.toLowerCase();

    // Core / Abdomen
    if (n.contains('core') ||
        n.contains('plancha') ||
        n.contains('rueda') ||
        n.contains('woodchopper') ||
        n.contains('abdominal') ||
        n.contains('piernas colgado') ||
        n.contains('dead bug')) {
      return 'assets/coach_bro/exercises/ex_core_circuit.png';
    }

    // Hombros y Trapecio
    if (n.contains('encogimientos') || n.contains('trapecio')) {
      return 'assets/coach_bro/exercises/ex_shrugs.png';
    }
    if (n.contains('face pull') ||
        n.contains('pájaros') ||
        n.contains('pajaros') ||
        n.contains('peck deck invertido')) {
      return 'assets/coach_bro/exercises/ex_face_pull.png';
    }
    if (n.contains('laterales') || n.contains('mentón') || n.contains('menton')) {
      return 'assets/coach_bro/exercises/ex_lateral_raise.png';
    }
    if (n.contains('militar') || n.contains('hombro')) {
      return 'assets/coach_bro/exercises/ex_military_press.png';
    }

    // Pierna: Gemelos, Cuádriceps, Femoral, Peso Muerto, Prensa, Goblet, Zancadas/Búlgara, Sentadilla
    if (n.contains('elevación de talones') ||
        n.contains('elevacion de talones') ||
        n.contains('gemelos')) {
      return 'assets/coach_bro/exercises/ex_calf_raise.png';
    }
    if (n.contains('extensiones cuádriceps') ||
        n.contains('extensiones cuadriceps') ||
        n.contains('cuádriceps') ||
        n.contains('cuadriceps') ||
        n.contains('sissy')) {
      return 'assets/coach_bro/exercises/ex_leg_extension.png';
    }
    if (n.contains('curl femoral') || n.contains('femoral')) {
      return 'assets/coach_bro/exercises/ex_leg_curl.png';
    }
    if (n.contains('peso muerto') ||
        n.contains('rumano') ||
        n.contains('buenos días') ||
        n.contains('buenos dias') ||
        n.contains('hiperextensiones')) {
      return 'assets/coach_bro/exercises/ex_rdl.png';
    }
    if (n.contains('prensa')) {
      return 'assets/coach_bro/exercises/ex_leg_press.png';
    }
    if ((n.contains('copa') && n.contains('sentadilla')) ||
        n.contains('goblet')) {
      return 'assets/coach_bro/exercises/ex_goblet_squat.png';
    }
    if (n.contains('zancadas') || n.contains('búlgara') || n.contains('bulgara')) {
      return 'assets/coach_bro/exercises/ex_lunges.png';
    }
    if (n.contains('sentadilla') || n.contains('hack')) {
      return 'assets/coach_bro/exercises/ex_squat.png';
    }

    // Brazos: Tríceps vs Bíceps
    if (n.contains('tríceps') ||
        n.contains('triceps') ||
        n.contains('francés') ||
        n.contains('frances') ||
        n.contains('patada en polea')) {
      return 'assets/coach_bro/exercises/ex_triceps_pushdown.png';
    }
    if (n.contains('curl') || n.contains('bíceps') || n.contains('biceps')) {
      return 'assets/coach_bro/exercises/ex_bicep_curl.png';
    }

    // Espalda: Pull-over, Remo mancuerna, Remo barra/polea, Jalón/Dominadas
    if (n.contains('pull-over') || n.contains('pullover')) {
      return 'assets/coach_bro/exercises/ex_pullover.png';
    }
    if (n.contains('mancuerna') && n.contains('remo')) {
      return 'assets/coach_bro/exercises/ex_dumbbell_row.png';
    }
    if (n.contains('unilateral') && n.contains('remo')) {
      return 'assets/coach_bro/exercises/ex_dumbbell_row.png';
    }
    if (n.contains('remo')) {
      return 'assets/coach_bro/exercises/ex_barbell_row.png';
    }
    if (n.contains('jalón') || n.contains('jalon') || n.contains('dominadas')) {
      return 'assets/coach_bro/exercises/ex_lat_pulldown.png';
    }

    // Pecho: Peck Deck/Aperturas, Fondos, Press Inclinado, Press de Banca
    if (n.contains('aperturas') || n.contains('peck deck')) {
      return 'assets/coach_bro/exercises/ex_peck_deck.png';
    }
    if (n.contains('fondos') || n.contains('declinado')) {
      return 'assets/coach_bro/exercises/ex_dips.png';
    }
    if (n.contains('inclinado')) {
      return 'assets/coach_bro/exercises/ex_incline_press.png';
    }
    if (n.contains('press') || n.contains('banca')) {
      return 'assets/coach_bro/exercises/ex_bench_press.png';
    }

    return 'assets/coach_bro/exercises/ex_bench_press.png';
  }

  static String cueForExercise(String exerciseName) {
    final asset = assetForExercise(exerciseName);
    return switch (asset) {
      'assets/coach_bro/exercises/ex_bench_press.png' =>
        'Retrae escápulas, pies firmes en el piso y controla la bajada 2-3s antes de empujar.',
      'assets/coach_bro/exercises/ex_incline_press.png' =>
        'Banco a 30°, codos a 45° del torso y sube controlando el pectoral superior.',
      'assets/coach_bro/exercises/ex_dips.png' =>
        'Inclina ligeramente el torso hacia adelante y baja controlado sin forzar hombros.',
      'assets/coach_bro/exercises/ex_peck_deck.png' =>
        'Pecho alto, ligera flexión de codos y aprieta 1 segundo al juntar al frente.',
      'assets/coach_bro/exercises/ex_triceps_pushdown.png' =>
        'Codos pegados a las costillas sin balancear el torso; extiende completo abajo.',
      'assets/coach_bro/exercises/ex_lat_pulldown.png' =>
        'Deprime escápulas primero y lleva los codos hacia tus costillas sin balancearte.',
      'assets/coach_bro/exercises/ex_barbell_row.png' =>
        'Espalda neutra a 45°, tira hacia la cadera y junta los omóplatos arriba.',
      'assets/coach_bro/exercises/ex_dumbbell_row.png' =>
        'Apoyo firme en el banco, tira hacia la cadera y haz pausa de 1 segundo arriba.',
      'assets/coach_bro/exercises/ex_pullover.png' =>
        'Brazos semirrígidos, empuja con los codos hacia los bolsillos sintiendo el dorsal.',
      'assets/coach_bro/exercises/ex_bicep_curl.png' =>
        'Codos fijos al torso sin balanceo lumbar; controla la bajada en 2 segundos.',
      'assets/coach_bro/exercises/ex_squat.png' =>
        'Respira profundo al core, rodillas alineadas con las puntas y rompe el paralelo.',
      'assets/coach_bro/exercises/ex_goblet_squat.png' =>
        'Torso erguido, mancuerna pegada al pecho y baja controlado entre las rodillas.',
      'assets/coach_bro/exercises/ex_leg_press.png' =>
        'No despegues la zona lumbar del respaldo y evita bloquear las rodillas arriba.',
      'assets/coach_bro/exercises/ex_rdl.png' =>
        'Bisagra pura de cadera llevando glúteos atrás con espalda recta hasta estirar isquios.',
      'assets/coach_bro/exercises/ex_leg_extension.png' =>
        'Extiende completo haciendo una pausa de 1s arriba apretando el cuádriceps.',
      'assets/coach_bro/exercises/ex_leg_curl.png' =>
        'Cadera pegada al banco en todo momento; controla la bajada sin dejar caer el peso.',
      'assets/coach_bro/exercises/ex_calf_raise.png' =>
        'Pausa de 1s estirando abajo y 1s arriba para eliminar el rebote del tendón.',
      'assets/coach_bro/exercises/ex_lunges.png' =>
        'Pasos largos y estables, torso firme y empuja desde el talón de la pierna delantera.',
      'assets/coach_bro/exercises/ex_military_press.png' =>
        'Aprieta abdomen y glúteos para no arquear la espalda baja al empujar arriba.',
      'assets/coach_bro/exercises/ex_lateral_raise.png' =>
        'Guía con los codos en plano escapular sin encoger el trapecio.',
      'assets/coach_bro/exercises/ex_face_pull.png' =>
        'Lleva la cuerda hacia la frente rotando externamente los hombros al final.',
      'assets/coach_bro/exercises/ex_shrugs.png' =>
        'Elevación vertical limpia con pausa de 1s arriba, sin rotar los hombros.',
      'assets/coach_bro/exercises/ex_core_circuit.png' =>
        'Aprieta abdomen y glúteos en retroversión pélvica. Calidad de tensión sobre velocidad.',
      _ => 'Mantén la técnica limpia, respira controlado y busca mejorar tu marca anterior.',
    };
  }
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
