import '../../core/utils/unit_converter.dart';

class RoutineDay {
  const RoutineDay({
    required this.id,
    required this.dayNumber,
    required this.title,
    required this.focus,
    this.cardioFinisher,
    this.exercises = const [],
  });

  final int id;
  final int dayNumber;
  final String title;
  final String focus;
  final String? cardioFinisher;
  final List<RoutineExercise> exercises;

  RoutineDay copyWith({
    int? id,
    int? dayNumber,
    String? title,
    String? focus,
    String? cardioFinisher,
    List<RoutineExercise>? exercises,
  }) {
    return RoutineDay(
      id: id ?? this.id,
      dayNumber: dayNumber ?? this.dayNumber,
      title: title ?? this.title,
      focus: focus ?? this.focus,
      cardioFinisher: cardioFinisher ?? this.cardioFinisher,
      exercises: exercises ?? this.exercises,
    );
  }
}

class RoutineExercise {
  const RoutineExercise({
    required this.id,
    required this.routineDayId,
    required this.orderIndex,
    required this.name,
    required this.targetSets,
    required this.targetReps,
    required this.restSeconds,
    this.technicalNotes,
    this.isSuperset = false,
    this.isDropSetLast = false,
    this.variants = const [],
  });

  final int id;
  final int routineDayId;
  final int orderIndex;
  final String name;
  final int targetSets;
  final String targetReps;
  final int restSeconds;
  final String? technicalNotes;
  final bool isSuperset;
  final bool isDropSetLast;
  final List<ExerciseVariant> variants;

  RoutineExercise copyWith({
    int? id,
    int? routineDayId,
    int? orderIndex,
    String? name,
    int? targetSets,
    String? targetReps,
    int? restSeconds,
    String? technicalNotes,
    bool? isSuperset,
    bool? isDropSetLast,
    List<ExerciseVariant>? variants,
  }) {
    return RoutineExercise(
      id: id ?? this.id,
      routineDayId: routineDayId ?? this.routineDayId,
      orderIndex: orderIndex ?? this.orderIndex,
      name: name ?? this.name,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps ?? this.targetReps,
      restSeconds: restSeconds ?? this.restSeconds,
      technicalNotes: technicalNotes ?? this.technicalNotes,
      isSuperset: isSuperset ?? this.isSuperset,
      isDropSetLast: isDropSetLast ?? this.isDropSetLast,
      variants: variants ?? this.variants,
    );
  }
}

class ExerciseVariant {
  const ExerciseVariant({
    required this.id,
    required this.routineExerciseId,
    required this.name,
    this.notes,
  });

  final int id;
  final int routineExerciseId;
  final String name;
  final String? notes;
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.routineDayId,
    required this.routineDayTitle,
    required this.startedAt,
    this.completedAt,
    this.notes,
    this.cardioCompleted = false,
    this.cardioNotes,
    this.sets = const [],
  });

  final int id;
  final int routineDayId;
  final String routineDayTitle;
  final DateTime startedAt;
  final DateTime? completedAt;
  final String? notes;
  final bool cardioCompleted;
  final String? cardioNotes;
  final List<WorkoutSetLog> sets;

  bool get isCompleted => completedAt != null;

  int get completedSetsCount => sets.where((s) => s.completed).length;

  double get totalVolumeKg => sets
      .where((s) => s.completed)
      .fold(
        0.0,
        (sum, s) =>
            sum +
            (UnitConverter.convert(s.weight, s.unit, WeightUnit.kg) * s.reps),
      );
}

class WorkoutSetLog {
  const WorkoutSetLog({
    this.id,
    required this.sessionId,
    required this.routineExerciseId,
    required this.executedExerciseName,
    this.variantId,
    required this.setNumber,
    required this.weight,
    required this.unit,
    required this.reps,
    required this.completed,
    this.exerciseNotes,
    required this.loggedAt,
  });

  final int? id;
  final int sessionId;
  final int routineExerciseId;
  final String executedExerciseName;
  final int? variantId;
  final int setNumber;
  final double weight;
  final WeightUnit unit;
  final int reps;
  final bool completed;
  final String? exerciseNotes;
  final DateTime loggedAt;

  WorkoutSetLog copyWith({
    int? id,
    int? sessionId,
    int? routineExerciseId,
    String? executedExerciseName,
    int? variantId,
    bool clearVariantId = false,
    int? setNumber,
    double? weight,
    WeightUnit? unit,
    int? reps,
    bool? completed,
    String? exerciseNotes,
    DateTime? loggedAt,
  }) {
    return WorkoutSetLog(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      routineExerciseId: routineExerciseId ?? this.routineExerciseId,
      executedExerciseName: executedExerciseName ?? this.executedExerciseName,
      variantId: clearVariantId ? null : (variantId ?? this.variantId),
      setNumber: setNumber ?? this.setNumber,
      weight: weight ?? this.weight,
      unit: unit ?? this.unit,
      reps: reps ?? this.reps,
      completed: completed ?? this.completed,
      exerciseNotes: exerciseNotes ?? this.exerciseNotes,
      loggedAt: loggedAt ?? this.loggedAt,
    );
  }
}

class ExerciseHistoryEntry {
  const ExerciseHistoryEntry({
    required this.executedExerciseName,
    required this.sessionDate,
    required this.sets,
  });

  final String executedExerciseName;
  final DateTime sessionDate;
  final List<WorkoutSetLog> sets;

  String get summaryText {
    if (sets.isEmpty) return 'Sin registros previos';
    final topSet = sets.reduce(
      (a, b) =>
          UnitConverter.convert(a.weight, a.unit, WeightUnit.kg) >=
                  UnitConverter.convert(b.weight, b.unit, WeightUnit.kg)
              ? a
              : b,
    );
    final setsSummary = sets
        .map(
          (s) =>
              '${UnitConverter.formatWeight(s.weight, s.unit)} × ${s.reps}',
        )
        .join(' · ');
    return 'Última vez (${topSet.executedExerciseName}): $setsSummary';
  }
}

class PersonalRecord {
  const PersonalRecord({
    required this.exerciseName,
    required this.weight,
    required this.unit,
    required this.reps,
    required this.achievedAt,
  });

  final String exerciseName;
  final double weight;
  final WeightUnit unit;
  final int reps;
  final DateTime achievedAt;

  double get weightKg => UnitConverter.convert(weight, unit, WeightUnit.kg);

  /// Fórmula Epley para 1RM estimado.
  double get estimated1RmKg => reps <= 1 ? weightKg : weightKg * (1 + reps / 30);
}
