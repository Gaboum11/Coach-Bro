import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/unit_converter.dart';
import '../../data/database/routine_templates.dart';
import '../../data/services/rest_timer_overlay_service.dart';
import '../../domain/models/user_onboarding_models.dart';
import '../../domain/models/workout_models.dart';
import 'database_provider.dart';
import 'nutrition_providers.dart';
import 'progress_providers.dart';

const String kSyncedRoutineDayKey = 'synced_routine_day_number';

final activeRoutineTemplateProvider = FutureProvider<RoutineTemplate>((
  ref,
) async {
  final db = ref.watch(appDatabaseProvider);
  final id = await db.getActiveRoutineTemplateId();
  for (final t in kRoutineTemplates) {
    if (t.id == id) return t;
  }
  final customName =
      await db.getSetting('active_routine_template_name') ??
      'Rutina Personalizada';
  final customTag =
      await db.getSetting('active_routine_template_tag') ??
      'Adaptada a tu equipo';
  final days = await ref.watch(workoutRepositoryProvider).getRoutineDays();
  return RoutineTemplate(
    id: id,
    name: customName,
    shortTag: customTag,
    daysPerWeek: days.isEmpty ? 5 : days.length,
    goalSummary: 'Plan diseñado por GymBro según tu perfil y máquinas.',
    idealFor: 'Tu equipo y objetivo actuales.',
    days: const [],
  );
});

final routineDaysProvider = FutureProvider<List<RoutineDay>>((ref) async {
  return ref.watch(workoutRepositoryProvider).getRoutineDays();
});

final recommendedRoutineDayProvider = FutureProvider<RoutineDay>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  final days = await ref.watch(routineDaysProvider.future);
  final syncedRaw = await db.getSetting(kSyncedRoutineDayKey);
  final syncedDayNum = int.tryParse(syncedRaw ?? '');
  if (syncedDayNum != null && syncedDayNum >= 1 && syncedDayNum <= days.length) {
    for (final d in days) {
      if (d.dayNumber == syncedDayNum) return d;
    }
  }
  return ref.watch(workoutRepositoryProvider).getRecommendedRoutineDay();
});

class RoutineDaySyncController {
  RoutineDaySyncController(this._ref);
  final Ref _ref;

  /// Sincroniza el día actual de la rutina (1..N) para que Hoy, GymBro y el
  /// acceso rápido apunten al día que el usuario va a entrenar hoy.
  Future<void> setTodayRoutineDay(int dayNumber) async {
    final days = await _ref.read(workoutRepositoryProvider).getRoutineDays();
    final maxDays = days.isEmpty ? 5 : days.length;
    final clamped = dayNumber.clamp(1, maxDays);
    await _ref
        .read(appDatabaseProvider)
        .setSetting(kSyncedRoutineDayKey, '$clamped');
    _ref.invalidate(recommendedRoutineDayProvider);
  }

  /// Cambia la rutina activa (preservando todo el historial y PRs previos).
  Future<void> switchRoutineTemplate(
    RoutineTemplate template, {
    int initialSyncedDay = 1,
  }) async {
    await _ref
        .read(appDatabaseProvider)
        .switchRoutineTemplate(template, initialSyncedDay: initialSyncedDay);
    _ref.invalidate(activeRoutineTemplateProvider);
    _ref.invalidate(routineDaysProvider);
    _ref.invalidate(recommendedRoutineDayProvider);
  }

  /// Aplica todo el plan calculado en el onboarding de GymBro:
  /// metas nutricionales, peso inicial, perfil guardado, rutina adaptada al equipo
  /// y día sincronizado de hoy.
  Future<void> applyOnboardingPlan(UserOnboardingResult result) async {
    final db = _ref.read(appDatabaseProvider);
    await db.setSetting('user_age', '${result.age}');
    await db.setSetting('user_height_cm', result.heightCm.toStringAsFixed(0));
    await db.setSetting('user_sex', result.sex.name);
    await db.setSetting('user_goal', result.goal.name);
    await db.setSetting('user_days_per_week', '${result.daysPerWeek}');
    await db.setSetting('user_activity_level', result.activityLevel.name);

    await _ref
        .read(nutritionControllerProvider)
        .updateGoals(result.nutritionPlan.goals);
    await _ref
        .read(progressControllerProvider)
        .logWeight(
          value: result.weightKg,
          unit: WeightUnit.kg,
          notes: 'Peso inicial configurado con GymBro',
        );

    await switchRoutineTemplate(
      result.routineResult.template,
      initialSyncedDay: result.selectedTodayDayNumber,
    );
  }
}

final routineDaySyncControllerProvider = Provider<RoutineDaySyncController>((
  ref,
) {
  return RoutineDaySyncController(ref);
});

final completedSessionsProvider = FutureProvider<List<WorkoutSession>>((
  ref,
) async {
  return ref.watch(workoutRepositoryProvider).getCompletedSessions();
});

final personalRecordsProvider = FutureProvider<List<PersonalRecord>>((
  ref,
) async {
  return ref.watch(workoutRepositoryProvider).getPersonalRecords();
});

class RestTimerState {
  const RestTimerState({
    this.isActive = false,
    this.isPaused = false,
    this.remainingSeconds = 0,
    this.totalSeconds = AppConstants.defaultRestSeconds,
    this.preferredDuration = AppConstants.defaultRestSeconds,
    this.exerciseLabel,
    this.justFinished = false,
  });

  final bool isActive;
  final bool isPaused;
  final int remainingSeconds;
  final int totalSeconds;
  final int preferredDuration;
  final String? exerciseLabel;
  final bool justFinished;

  double get progress =>
      totalSeconds <= 0 ? 0.0 : (remainingSeconds / totalSeconds).clamp(0.0, 1.0);

  RestTimerState copyWith({
    bool? isActive,
    bool? isPaused,
    int? remainingSeconds,
    int? totalSeconds,
    int? preferredDuration,
    String? exerciseLabel,
    bool? justFinished,
  }) {
    return RestTimerState(
      isActive: isActive ?? this.isActive,
      isPaused: isPaused ?? this.isPaused,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      preferredDuration: preferredDuration ?? this.preferredDuration,
      exerciseLabel: exerciseLabel ?? this.exerciseLabel,
      justFinished: justFinished ?? this.justFinished,
    );
  }
}

class RestTimerNotifier extends Notifier<RestTimerState> {
  Timer? _timer;

  @override
  RestTimerState build() {
    ref.onDispose(() {
      _timer?.cancel();
    });
    return const RestTimerState();
  }

  void setPreferredDuration(int seconds) {
    state = state.copyWith(preferredDuration: seconds);
    if (state.isActive) {
      start(seconds: seconds, exerciseLabel: state.exerciseLabel);
    }
  }

  void start({int? seconds, String? exerciseLabel}) {
    _timer?.cancel();
    final duration = seconds ?? state.preferredDuration;
    state = state.copyWith(
      isActive: true,
      isPaused: false,
      remainingSeconds: duration,
      totalSeconds: duration,
      exerciseLabel: exerciseLabel,
      justFinished: false,
    );

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.isPaused) return;
      if (state.remainingSeconds <= 1) {
        _timer?.cancel();
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        state = state.copyWith(
          isActive: true,
          isPaused: false,
          remainingSeconds: 0,
          justFinished: true,
        );
      } else {
        state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
      }
    });
  }

  void togglePause() {
    if (!state.isActive || state.justFinished) return;
    state = state.copyWith(isPaused: !state.isPaused);
  }

  void addSeconds(int delta) {
    if (!state.isActive) return;
    final nextRemaining = (state.remainingSeconds + delta).clamp(5, 600);
    final nextTotal =
        nextRemaining > state.totalSeconds ? nextRemaining : state.totalSeconds;
    state = state.copyWith(
      remainingSeconds: nextRemaining,
      totalSeconds: nextTotal,
      justFinished: false,
    );
    if (_timer == null || !_timer!.isActive) {
      start(seconds: nextRemaining, exerciseLabel: state.exerciseLabel);
    }
  }

  void syncFromOverlay({
    required int remainingSeconds,
    required bool dismissed,
  }) {
    if (!state.isActive) return;
    if (dismissed) {
      dismiss();
      return;
    }
    if (remainingSeconds <= 0) {
      _timer?.cancel();
      state = state.copyWith(
        isActive: true,
        isPaused: false,
        remainingSeconds: 0,
        justFinished: true,
      );
    } else {
      start(seconds: remainingSeconds, exerciseLabel: state.exerciseLabel);
    }
  }

  void dismiss() {
    _timer?.cancel();
    unawaited(RestTimerOverlayService.stopOverlay());
    state = RestTimerState(preferredDuration: state.preferredDuration);
  }
}

final restTimerProvider = NotifierProvider<RestTimerNotifier, RestTimerState>(
  RestTimerNotifier.new,
);

class EditableSetRow {
  const EditableSetRow({
    required this.setNumber,
    required this.weight,
    required this.reps,
    required this.completed,
    required this.unit,
  });

  final int setNumber;
  final double weight;
  final int reps;
  final bool completed;
  final WeightUnit unit;

  EditableSetRow copyWith({
    int? setNumber,
    double? weight,
    int? reps,
    bool? completed,
    WeightUnit? unit,
  }) {
    return EditableSetRow(
      setNumber: setNumber ?? this.setNumber,
      weight: weight ?? this.weight,
      reps: reps ?? this.reps,
      completed: completed ?? this.completed,
      unit: unit ?? this.unit,
    );
  }
}

class ActiveWorkoutState {
  const ActiveWorkoutState({
    this.isLoading = false,
    this.session,
    this.routineDay,
    this.unit = WeightUnit.kg,
    this.selectedVariants = const {},
    this.setsByExercise = const {},
    this.historyByExercise = const {},
    this.notesByExercise = const {},
    this.sessionNotes = '',
    this.cardioCompleted = false,
  });

  final bool isLoading;
  final WorkoutSession? session;
  final RoutineDay? routineDay;
  final WeightUnit unit;
  final Map<int, ExerciseVariant?> selectedVariants;
  final Map<int, List<EditableSetRow>> setsByExercise;
  final Map<int, ExerciseHistoryEntry?> historyByExercise;
  final Map<int, String> notesByExercise;
  final String sessionNotes;
  final bool cardioCompleted;

  bool get hasActiveSession => session != null && routineDay != null;

  int get completedSetsCount => setsByExercise.values
      .expand((rows) => rows)
      .where((row) => row.completed)
      .length;

  int get totalSetsCount =>
      setsByExercise.values.expand((rows) => rows).length;

  String activeExerciseName(RoutineExercise exercise) {
    final variant = selectedVariants[exercise.id];
    return variant?.name ?? exercise.name;
  }

  ActiveWorkoutState copyWith({
    bool? isLoading,
    WorkoutSession? session,
    bool clearSession = false,
    RoutineDay? routineDay,
    bool clearRoutineDay = false,
    WeightUnit? unit,
    Map<int, ExerciseVariant?>? selectedVariants,
    Map<int, List<EditableSetRow>>? setsByExercise,
    Map<int, ExerciseHistoryEntry?>? historyByExercise,
    Map<int, String>? notesByExercise,
    String? sessionNotes,
    bool? cardioCompleted,
  }) {
    return ActiveWorkoutState(
      isLoading: isLoading ?? this.isLoading,
      session: clearSession ? null : (session ?? this.session),
      routineDay: clearRoutineDay ? null : (routineDay ?? this.routineDay),
      unit: unit ?? this.unit,
      selectedVariants: selectedVariants ?? this.selectedVariants,
      setsByExercise: setsByExercise ?? this.setsByExercise,
      historyByExercise: historyByExercise ?? this.historyByExercise,
      notesByExercise: notesByExercise ?? this.notesByExercise,
      sessionNotes: sessionNotes ?? this.sessionNotes,
      cardioCompleted: cardioCompleted ?? this.cardioCompleted,
    );
  }
}

class ActiveWorkoutNotifier extends Notifier<ActiveWorkoutState> {
  @override
  ActiveWorkoutState build() {
    return const ActiveWorkoutState();
  }

  Future<void> restoreActiveSessionIfAny() async {
    final repo = ref.read(workoutRepositoryProvider);
    final active = await repo.getActiveWorkoutSession();
    if (active == null) return;
    final day = await repo.getRoutineDayById(active.routineDayId);
    if (day == null) return;
    await _hydrateSession(active, day);
  }

  Future<void> startOrResumeDay(RoutineDay day) async {
    state = state.copyWith(isLoading: true);
    final repo = ref.read(workoutRepositoryProvider);

    final existing = await repo.getActiveWorkoutSession();
    WorkoutSession session;
    if (existing != null && existing.routineDayId == day.id) {
      session = existing;
    } else {
      session = await repo.startWorkoutSession(day.id);
    }

    await _hydrateSession(session, day);
  }

  Future<void> _hydrateSession(WorkoutSession session, RoutineDay day) async {
    final repo = ref.read(workoutRepositoryProvider);
    final selectedVariants = <int, ExerciseVariant?>{};
    final setsByExercise = <int, List<EditableSetRow>>{};
    final historyByExercise = <int, ExerciseHistoryEntry?>{};
    final notesByExercise = <int, String>{};
    var detectedUnit = state.unit;

    for (final exercise in day.exercises) {
      final history = await repo.getLastHistoryForExercise(
        routineExerciseId: exercise.id,
        excludeSessionId: session.id,
      );
      historyByExercise[exercise.id] = history;

      final loggedSets = session.sets
          .where((s) => s.routineExerciseId == exercise.id)
          .toList()
        ..sort((a, b) => a.setNumber.compareTo(b.setNumber));

      if (loggedSets.isNotEmpty) {
        detectedUnit = loggedSets.first.unit;
        final variantId = loggedSets.first.variantId;
        if (variantId != null) {
          for (final v in exercise.variants) {
            if (v.id == variantId) {
              selectedVariants[exercise.id] = v;
              break;
            }
          }
        }
        final note = loggedSets
            .map((s) => s.exerciseNotes)
            .whereType<String>()
            .firstWhere((n) => n.isNotEmpty, orElse: () => '');
        if (note.isNotEmpty) {
          notesByExercise[exercise.id] = note;
        }
      }

      final rowCount = loggedSets.length > exercise.targetSets
          ? loggedSets.length
          : exercise.targetSets;
      final defaultReps = _parseDefaultReps(exercise.targetReps);

      final rows = <EditableSetRow>[];
      for (var i = 1; i <= rowCount; i++) {
        final existingLog = loggedSets.where((s) => s.setNumber == i).firstOrNull;
        if (existingLog != null) {
          rows.add(
            EditableSetRow(
              setNumber: i,
              weight: existingLog.weight,
              reps: existingLog.reps,
              completed: existingLog.completed,
              unit: existingLog.unit,
            ),
          );
        } else {
          final histSet = history != null && history.sets.length >= i
              ? history.sets[i - 1]
              : (history != null && history.sets.isNotEmpty
                  ? history.sets.last
                  : null);
          rows.add(
            EditableSetRow(
              setNumber: i,
              weight: histSet != null
                  ? double.parse(
                      UnitConverter.convert(
                        histSet.weight,
                        histSet.unit,
                        detectedUnit,
                      ).toStringAsFixed(1),
                    )
                  : 0.0,
              reps: histSet?.reps ?? defaultReps,
              completed: false,
              unit: detectedUnit,
            ),
          );
        }
      }
      setsByExercise[exercise.id] = rows;
    }

    state = ActiveWorkoutState(
      isLoading: false,
      session: session,
      routineDay: day,
      unit: detectedUnit,
      selectedVariants: selectedVariants,
      setsByExercise: setsByExercise,
      historyByExercise: historyByExercise,
      notesByExercise: notesByExercise,
      sessionNotes: session.notes ?? '',
      cardioCompleted: session.cardioCompleted,
    );
  }

  Future<void> toggleUnit(WeightUnit nextUnit) async {
    if (state.unit == nextUnit) return;
    final previousUnit = state.unit;
    final updatedMap = <int, List<EditableSetRow>>{};

    for (final entry in state.setsByExercise.entries) {
      updatedMap[entry.key] = entry.value.map((row) {
        final converted = row.weight == 0
            ? 0.0
            : double.parse(
                UnitConverter.convert(
                  row.weight,
                  previousUnit,
                  nextUnit,
                ).toStringAsFixed(1),
              );
        return row.copyWith(weight: converted, unit: nextUnit);
      }).toList();
    }

    state = state.copyWith(unit: nextUnit, setsByExercise: updatedMap);

    // Persiste las series ya completadas con la nueva unidad
    final day = state.routineDay;
    if (day != null) {
      for (final ex in day.exercises) {
        final rows = updatedMap[ex.id] ?? const [];
        for (final row in rows) {
          if (row.completed || row.weight > 0) {
            await _persistSetRow(ex, row);
          }
        }
      }
    }
  }

  Future<void> selectVariant(
    RoutineExercise exercise,
    ExerciseVariant? variant,
  ) async {
    final nextVariants = Map<int, ExerciseVariant?>.from(state.selectedVariants);
    nextVariants[exercise.id] = variant;
    state = state.copyWith(selectedVariants: nextVariants);

    final rows = state.setsByExercise[exercise.id] ?? const [];
    for (final row in rows) {
      if (row.completed || row.weight > 0) {
        await _persistSetRow(exercise, row);
      }
    }
  }

  Future<void> updateSet({
    required RoutineExercise exercise,
    required int setNumber,
    double? weight,
    int? reps,
    bool? completed,
  }) async {
    final currentRows = List<EditableSetRow>.from(
      state.setsByExercise[exercise.id] ?? const [],
    );
    final idx = currentRows.indexWhere((r) => r.setNumber == setNumber);
    if (idx == -1) return;

    final prev = currentRows[idx];
    final next = prev.copyWith(
      weight: weight ?? prev.weight,
      reps: reps ?? prev.reps,
      completed: completed ?? prev.completed,
      unit: state.unit,
    );
    currentRows[idx] = next;

    final nextMap = Map<int, List<EditableSetRow>>.from(state.setsByExercise);
    nextMap[exercise.id] = currentRows;
    state = state.copyWith(setsByExercise: nextMap);

    await _persistSetRow(exercise, next);

    if (completed == true && !prev.completed) {
      HapticFeedback.lightImpact();
      final timerNotifier = ref.read(restTimerProvider.notifier);
      final preferred = ref.read(restTimerProvider).preferredDuration;
      timerNotifier.start(
        seconds: preferred > 0 ? preferred : exercise.restSeconds,
        exerciseLabel: state.activeExerciseName(exercise),
      );
    }
  }

  void addExtraSet(RoutineExercise exercise) {
    final currentRows = List<EditableSetRow>.from(
      state.setsByExercise[exercise.id] ?? const [],
    );
    final last = currentRows.isNotEmpty ? currentRows.last : null;
    currentRows.add(
      EditableSetRow(
        setNumber: currentRows.length + 1,
        weight: last?.weight ?? 0.0,
        reps: last?.reps ?? _parseDefaultReps(exercise.targetReps),
        completed: false,
        unit: state.unit,
      ),
    );
    final nextMap = Map<int, List<EditableSetRow>>.from(state.setsByExercise);
    nextMap[exercise.id] = currentRows;
    state = state.copyWith(setsByExercise: nextMap);
  }

  Future<void> updateExerciseNotes(
    RoutineExercise exercise,
    String notes,
  ) async {
    final nextNotes = Map<int, String>.from(state.notesByExercise);
    nextNotes[exercise.id] = notes;
    state = state.copyWith(notesByExercise: nextNotes);

    final rows = state.setsByExercise[exercise.id] ?? const [];
    if (rows.isNotEmpty) {
      await _persistSetRow(exercise, rows.first);
    }
  }

  Future<void> updateSessionNotes(String notes) async {
    state = state.copyWith(sessionNotes: notes);
    final session = state.session;
    if (session == null) return;
    await ref
        .read(workoutRepositoryProvider)
        .updateSessionMeta(sessionId: session.id, notes: notes);
  }

  Future<void> toggleCardioCompleted(bool value) async {
    state = state.copyWith(cardioCompleted: value);
    final session = state.session;
    if (session == null) return;
    await ref
        .read(workoutRepositoryProvider)
        .updateSessionMeta(sessionId: session.id, cardioCompleted: value);
  }

  Future<void> finishWorkout() async {
    final session = state.session;
    final day = state.routineDay;
    if (session == null || day == null) return;

    for (final ex in day.exercises) {
      final rows = state.setsByExercise[ex.id] ?? const [];
      for (final row in rows) {
        if (row.completed) {
          await _persistSetRow(ex, row);
        }
      }
    }

    await ref.read(workoutRepositoryProvider).completeWorkoutSession(session.id);
    final activeDays = await ref.read(workoutRepositoryProvider).getRoutineDays();
    final totalDays = activeDays.isEmpty ? 5 : activeDays.length;
    final nextDayNumber = (day.dayNumber % totalDays) + 1;
    await ref
        .read(appDatabaseProvider)
        .setSetting(kSyncedRoutineDayKey, '$nextDayNumber');
    ref.read(restTimerProvider.notifier).dismiss();
    state = ActiveWorkoutState(unit: state.unit);

    ref.invalidate(recommendedRoutineDayProvider);
    ref.invalidate(completedSessionsProvider);
    ref.invalidate(personalRecordsProvider);
  }

  Future<void> _persistSetRow(
    RoutineExercise exercise,
    EditableSetRow row,
  ) async {
    final session = state.session;
    if (session == null) return;
    final variant = state.selectedVariants[exercise.id];
    final notes = state.notesByExercise[exercise.id];

    await ref.read(workoutRepositoryProvider).upsertSetLog(
          WorkoutSetLog(
            sessionId: session.id,
            routineExerciseId: exercise.id,
            executedExerciseName: variant?.name ?? exercise.name,
            variantId: variant?.id,
            setNumber: row.setNumber,
            weight: row.weight,
            unit: row.unit,
            reps: row.reps,
            completed: row.completed,
            exerciseNotes: notes,
            loggedAt: DateTime.now(),
          ),
        );
  }

  static int _parseDefaultReps(String targetReps) {
    final match = RegExp(r'(\d+)').firstMatch(targetReps);
    if (match == null) return 10;
    return int.tryParse(match.group(1)!) ?? 10;
  }
}

final activeWorkoutProvider =
    NotifierProvider<ActiveWorkoutNotifier, ActiveWorkoutState>(
      ActiveWorkoutNotifier.new,
    );
