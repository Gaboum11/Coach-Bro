import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/models/progress_models.dart';
import '../../domain/repositories/progress_repository.dart';
import '../database/app_database.dart';

class ProgressRepositoryImpl implements ProgressRepository {
  ProgressRepositoryImpl(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<List<BodyWeightEntry>> getBodyWeightHistory({int limit = 30}) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'body_weight_logs',
      orderBy: 'date_key ASC',
      limit: limit,
    );

    return rows
        .map(
          (row) => BodyWeightEntry(
            id: row['id'] as int?,
            dateKey: row['date_key'] as String,
            weightKg: (row['weight_kg'] as num).toDouble(),
            recordedAt: DateTime.parse(row['recorded_at'] as String),
            notes: row['notes'] as String?,
          ),
        )
        .toList();
  }

  @override
  Future<BodyWeightEntry?> getLatestBodyWeight() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'body_weight_logs',
      orderBy: 'date_key DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return BodyWeightEntry(
      id: row['id'] as int?,
      dateKey: row['date_key'] as String,
      weightKg: (row['weight_kg'] as num).toDouble(),
      recordedAt: DateTime.parse(row['recorded_at'] as String),
      notes: row['notes'] as String?,
    );
  }

  @override
  Future<void> logBodyWeight({
    required double weightKg,
    DateTime? date,
    String? notes,
  }) async {
    final db = await _appDatabase.database;
    final timestamp = date ?? DateTime.now();
    await db.insert(
      'body_weight_logs',
      {
        'date_key': AppDateUtils.toDateKey(timestamp),
        'weight_kg': double.parse(weightKg.toStringAsFixed(2)),
        'recorded_at': timestamp.toIso8601String(),
        'notes': notes,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<DailyStepsEntry> getDailySteps(String dateKey) async {
    final db = await _appDatabase.database;
    final goalRows = await db.query('user_goals', where: 'id = 1', limit: 1);
    final defaultGoal = goalRows.isNotEmpty
        ? goalRows.first['daily_steps_goal'] as int
        : AppConstants.defaultDailyStepsGoal;

    final rows = await db.query(
      'daily_steps_logs',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );

    if (rows.isEmpty) {
      return DailyStepsEntry(
        dateKey: dateKey,
        steps: 0,
        goal: defaultGoal,
        updatedAt: DateTime.now(),
      );
    }

    final row = rows.first;
    return DailyStepsEntry(
      dateKey: row['date_key'] as String,
      steps: row['steps'] as int,
      goal: defaultGoal,
      updatedAt: DateTime.parse(row['updated_at'] as String),
    );
  }

  @override
  Future<void> updateDailySteps({
    required String dateKey,
    required int steps,
  }) async {
    final db = await _appDatabase.database;
    final goalRows = await db.query('user_goals', where: 'id = 1', limit: 1);
    final goal = goalRows.isNotEmpty
        ? goalRows.first['daily_steps_goal'] as int
        : AppConstants.defaultDailyStepsGoal;

    await db.insert(
      'daily_steps_logs',
      {
        'date_key': dateKey,
        'steps': steps < 0 ? 0 : steps,
        'goal': goal,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
