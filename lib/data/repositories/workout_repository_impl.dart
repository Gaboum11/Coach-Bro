import 'package:sqflite/sqflite.dart';

import '../../core/utils/unit_converter.dart';
import '../../domain/models/workout_models.dart';
import '../../domain/repositories/workout_repository.dart';
import '../database/app_database.dart';

class WorkoutRepositoryImpl implements WorkoutRepository {
  WorkoutRepositoryImpl(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<List<RoutineDay>> getRoutineDays() async {
    final db = await _appDatabase.database;
    final activeTemplateId = await _appDatabase.getActiveRoutineTemplateId();
    final dayRows = await db.query(
      'routine_days',
      where: 'template_id = ?',
      whereArgs: [activeTemplateId],
      orderBy: 'day_number ASC',
    );
    final exRows = await db.query(
      'routine_exercises',
      orderBy: 'routine_day_id ASC, order_index ASC',
    );
    final variantRows = await db.query(
      'exercise_variants',
      orderBy: 'id ASC',
    );

    final variantsByExercise = <int, List<ExerciseVariant>>{};
    for (final row in variantRows) {
      final exId = row['routine_exercise_id'] as int;
      variantsByExercise
          .putIfAbsent(exId, () => [])
          .add(
            ExerciseVariant(
              id: row['id'] as int,
              routineExerciseId: exId,
              name: row['name'] as String,
              notes: row['notes'] as String?,
            ),
          );
    }

    final exercisesByDay = <int, List<RoutineExercise>>{};
    for (final row in exRows) {
      final exId = row['id'] as int;
      final dayId = row['routine_day_id'] as int;
      exercisesByDay
          .putIfAbsent(dayId, () => [])
          .add(
            RoutineExercise(
              id: exId,
              routineDayId: dayId,
              orderIndex: row['order_index'] as int,
              name: row['name'] as String,
              targetSets: row['target_sets'] as int,
              targetReps: row['target_reps'] as String,
              restSeconds: row['rest_seconds'] as int,
              technicalNotes: row['technical_notes'] as String?,
              isSuperset: (row['is_superset'] as int) == 1,
              isDropSetLast: (row['is_drop_set_last'] as int) == 1,
              variants: variantsByExercise[exId] ?? const [],
            ),
          );
    }

    return dayRows.map((row) {
      final id = row['id'] as int;
      return RoutineDay(
        id: id,
        dayNumber: row['day_number'] as int,
        title: row['title'] as String,
        focus: row['focus'] as String,
        cardioFinisher: row['cardio_finisher'] as String?,
        exercises: exercisesByDay[id] ?? const [],
      );
    }).toList();
  }

  @override
  Future<RoutineDay?> getRoutineDayById(int routineDayId) async {
    final days = await getRoutineDays();
    for (final day in days) {
      if (day.id == routineDayId) return day;
    }
    return null;
  }

  @override
  Future<RoutineDay> getRecommendedRoutineDay() async {
    final db = await _appDatabase.database;
    final days = await getRoutineDays();
    if (days.isEmpty) {
      throw StateError('No hay rutinas cargadas en la base de datos.');
    }

    final lastCompleted = await db.rawQuery('''
      SELECT rd.day_number
      FROM workout_sessions ws
      INNER JOIN routine_days rd ON rd.id = ws.routine_day_id
      WHERE ws.completed_at IS NOT NULL
      ORDER BY ws.completed_at DESC
      LIMIT 1
    ''');

    if (lastCompleted.isEmpty) {
      return days.first;
    }

    final lastDayNumber = lastCompleted.first['day_number'] as int;
    final nextDayNumber = (lastDayNumber % days.length) + 1;
    return days.firstWhere(
      (d) => d.dayNumber == nextDayNumber,
      orElse: () => days.first,
    );
  }

  @override
  Future<WorkoutSession> startWorkoutSession(int routineDayId) async {
    final db = await _appDatabase.database;
    final now = DateTime.now();
    final sessionId = await db.insert('workout_sessions', {
      'routine_day_id': routineDayId,
      'started_at': now.toIso8601String(),
      'cardio_completed': 0,
    });

    final day = await getRoutineDayById(routineDayId);
    return WorkoutSession(
      id: sessionId,
      routineDayId: routineDayId,
      routineDayTitle: day?.title ?? 'Entrenamiento',
      startedAt: now,
      sets: const [],
    );
  }

  @override
  Future<WorkoutSession?> getActiveWorkoutSession() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'workout_sessions',
      where: 'completed_at IS NULL',
      orderBy: 'started_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return getWorkoutSessionById(rows.first['id'] as int);
  }

  @override
  Future<WorkoutSession?> getWorkoutSessionById(int sessionId) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT ws.*, rd.title AS routine_day_title
      FROM workout_sessions ws
      INNER JOIN routine_days rd ON rd.id = ws.routine_day_id
      WHERE ws.id = ?
      LIMIT 1
    ''',
      [sessionId],
    );

    if (rows.isEmpty) return null;
    final row = rows.first;
    final setRows = await db.query(
      'workout_set_logs',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'routine_exercise_id ASC, set_number ASC',
    );

    return WorkoutSession(
      id: row['id'] as int,
      routineDayId: row['routine_day_id'] as int,
      routineDayTitle: row['routine_day_title'] as String,
      startedAt: DateTime.parse(row['started_at'] as String),
      completedAt: row['completed_at'] != null
          ? DateTime.parse(row['completed_at'] as String)
          : null,
      notes: row['notes'] as String?,
      cardioCompleted: (row['cardio_completed'] as int) == 1,
      cardioNotes: row['cardio_notes'] as String?,
      sets: setRows.map(_mapSetLog).toList(),
    );
  }

  @override
  Future<void> upsertSetLog(WorkoutSetLog log) async {
    final db = await _appDatabase.database;
    await db.insert(
      'workout_set_logs',
      {
        'session_id': log.sessionId,
        'routine_exercise_id': log.routineExerciseId,
        'executed_exercise_name': log.executedExerciseName,
        'variant_id': log.variantId,
        'set_number': log.setNumber,
        'weight': log.weight,
        'unit': log.unit.label,
        'reps': log.reps,
        'completed': log.completed ? 1 : 0,
        'exercise_notes': log.exerciseNotes,
        'logged_at': log.loggedAt.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteSetLog(int setLogId) async {
    final db = await _appDatabase.database;
    await db.delete(
      'workout_set_logs',
      where: 'id = ?',
      whereArgs: [setLogId],
    );
  }

  @override
  Future<void> updateSessionMeta({
    required int sessionId,
    String? notes,
    bool? cardioCompleted,
    String? cardioNotes,
  }) async {
    final db = await _appDatabase.database;
    final values = <String, Object?>{};
    if (notes != null) values['notes'] = notes;
    if (cardioCompleted != null) {
      values['cardio_completed'] = cardioCompleted ? 1 : 0;
    }
    if (cardioNotes != null) values['cardio_notes'] = cardioNotes;
    if (values.isEmpty) return;

    await db.update(
      'workout_sessions',
      values,
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  @override
  Future<void> completeWorkoutSession(int sessionId) async {
    final db = await _appDatabase.database;
    await db.update(
      'workout_sessions',
      {'completed_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  @override
  Future<ExerciseHistoryEntry?> getLastHistoryForExercise({
    required int routineExerciseId,
    int? excludeSessionId,
  }) async {
    final db = await _appDatabase.database;

    final excludeClause = excludeSessionId != null
        ? 'AND wsl.session_id != ?'
        : '';
    final args = <Object>[
      routineExerciseId,
      ?excludeSessionId,
    ];

    final latestSessionRows = await db.rawQuery('''
      SELECT wsl.session_id, ws.started_at
      FROM workout_set_logs wsl
      INNER JOIN workout_sessions ws ON ws.id = wsl.session_id
      WHERE wsl.routine_exercise_id = ?
        AND wsl.completed = 1
        $excludeClause
      ORDER BY ws.started_at DESC
      LIMIT 1
    ''', args);

    if (latestSessionRows.isEmpty) return null;

    final lastSessionId = latestSessionRows.first['session_id'] as int;
    final sessionDate = DateTime.parse(
      latestSessionRows.first['started_at'] as String,
    );

    final setRows = await db.query(
      'workout_set_logs',
      where: 'session_id = ? AND routine_exercise_id = ? AND completed = 1',
      whereArgs: [lastSessionId, routineExerciseId],
      orderBy: 'set_number ASC',
    );

    if (setRows.isEmpty) return null;
    final sets = setRows.map(_mapSetLog).toList();

    return ExerciseHistoryEntry(
      executedExerciseName: sets.first.executedExerciseName,
      sessionDate: sessionDate,
      sets: sets,
    );
  }

  @override
  Future<List<WorkoutSession>> getCompletedSessions({int limit = 30}) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT ws.*, rd.title AS routine_day_title
      FROM workout_sessions ws
      INNER JOIN routine_days rd ON rd.id = ws.routine_day_id
      WHERE ws.completed_at IS NOT NULL
      ORDER BY ws.completed_at DESC
      LIMIT ?
    ''',
      [limit],
    );

    final sessions = <WorkoutSession>[];
    for (final row in rows) {
      final sessionId = row['id'] as int;
      final setRows = await db.query(
        'workout_set_logs',
        where: 'session_id = ?',
        whereArgs: [sessionId],
        orderBy: 'routine_exercise_id ASC, set_number ASC',
      );
      sessions.add(
        WorkoutSession(
          id: sessionId,
          routineDayId: row['routine_day_id'] as int,
          routineDayTitle: row['routine_day_title'] as String,
          startedAt: DateTime.parse(row['started_at'] as String),
          completedAt: DateTime.parse(row['completed_at'] as String),
          notes: row['notes'] as String?,
          cardioCompleted: (row['cardio_completed'] as int) == 1,
          cardioNotes: row['cardio_notes'] as String?,
          sets: setRows.map(_mapSetLog).toList(),
        ),
      );
    }

    return sessions;
  }

  @override
  Future<List<PersonalRecord>> getPersonalRecords() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'workout_set_logs',
      where: 'completed = 1 AND weight > 0 AND reps > 0',
      orderBy: 'logged_at DESC',
    );

    final bestByExercise = <String, PersonalRecord>{};
    for (final row in rows) {
      final log = _mapSetLog(row);
      final candidate = PersonalRecord(
        exerciseName: log.executedExerciseName,
        weight: log.weight,
        unit: log.unit,
        reps: log.reps,
        achievedAt: log.loggedAt,
      );
      final existing = bestByExercise[candidate.exerciseName];
      if (existing == null ||
          candidate.estimated1RmKg > existing.estimated1RmKg) {
        bestByExercise[candidate.exerciseName] = candidate;
      }
    }

    final records = bestByExercise.values.toList()
      ..sort((a, b) => b.estimated1RmKg.compareTo(a.estimated1RmKg));
    return records;
  }

  WorkoutSetLog _mapSetLog(Map<String, Object?> row) {
    return WorkoutSetLog(
      id: row['id'] as int?,
      sessionId: row['session_id'] as int,
      routineExerciseId: row['routine_exercise_id'] as int,
      executedExerciseName: row['executed_exercise_name'] as String,
      variantId: row['variant_id'] as int?,
      setNumber: row['set_number'] as int,
      weight: (row['weight'] as num).toDouble(),
      unit: WeightUnitX.fromString(row['unit'] as String),
      reps: row['reps'] as int,
      completed: (row['completed'] as int) == 1,
      exerciseNotes: row['exercise_notes'] as String?,
      loggedAt: DateTime.parse(row['logged_at'] as String),
    );
  }
}
