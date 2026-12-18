import '../models/workout_models.dart';

abstract class WorkoutRepository {
  Future<List<RoutineDay>> getRoutineDays();

  Future<RoutineDay?> getRoutineDayById(int routineDayId);

  Future<RoutineDay> getRecommendedRoutineDay();

  Future<WorkoutSession> startWorkoutSession(int routineDayId);

  Future<WorkoutSession?> getActiveWorkoutSession();

  Future<WorkoutSession?> getWorkoutSessionById(int sessionId);

  Future<void> upsertSetLog(WorkoutSetLog log);

  Future<void> deleteSetLog(int setLogId);

  Future<void> updateSessionMeta({
    required int sessionId,
    String? notes,
    bool? cardioCompleted,
    String? cardioNotes,
  });

  Future<void> completeWorkoutSession(int sessionId);

  Future<ExerciseHistoryEntry?> getLastHistoryForExercise({
    required int routineExerciseId,
    int? excludeSessionId,
  });

  Future<List<WorkoutSession>> getCompletedSessions({int limit = 30});

  Future<List<PersonalRecord>> getPersonalRecords();
}
