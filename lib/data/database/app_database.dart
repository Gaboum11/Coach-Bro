import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/date_utils.dart';
import 'routine_seed_data.dart';
import 'routine_templates.dart';

class AppDatabase {
  AppDatabase({this.customPath});

  static const String dbName = 'gymrat_tracker.db';
  static const int dbVersion = 4;

  final String? customPath;
  Database? _database;

  static bool _ffiInitialized = false;

  static void ensureInitializedForDesktopOrTest() {
    if (_ffiInitialized) return;
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    _ffiInitialized = true;
  }

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _open();
    return _database!;
  }

  Future<Database> _open() async {
    ensureInitializedForDesktopOrTest();
    final path = customPath ?? p.join(await getDatabasesPath(), dbName);
    return openDatabase(
      path,
      version: dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createSettingsTable(db);
        }
        if (oldVersion < 3) {
          await _migrateRoutineDaysToTemplates(db);
        }
        if (oldVersion < 4) {
          await _repairMissingExercises(db);
        }
      },
      onOpen: (db) async {
        await _repairMissingExercises(db);
      },
    );
  }

  Future<void> _migrateRoutineDaysToTemplates(Database db) async {
    await db.execute('''
      CREATE TABLE routine_days_v3 (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        template_id TEXT NOT NULL DEFAULT '$kDefaultRoutineTemplateId',
        day_number INTEGER NOT NULL,
        title TEXT NOT NULL,
        focus TEXT NOT NULL,
        cardio_finisher TEXT,
        UNIQUE(template_id, day_number)
      )
    ''');
    await db.execute('''
      INSERT INTO routine_days_v3 (id, template_id, day_number, title, focus, cardio_finisher)
      SELECT id, '$kDefaultRoutineTemplateId', day_number, title, focus, cardio_finisher
      FROM routine_days
    ''');
    await db.execute('DROP TABLE routine_days');
    await db.execute('ALTER TABLE routine_days_v3 RENAME TO routine_days');
  }

  /// Auto-repara cualquier día de rutina que haya quedado sin ejercicios
  /// (por ejemplo tras la migración v2 -> v3 con foreign_keys ON en SQLite).
  Future<void> _repairMissingExercises(Database db) async {
    final dayRows = await db.query('routine_days');
    if (dayRows.isEmpty) {
      final defaultTemplate = routineTemplateById(kDefaultRoutineTemplateId);
      await _insertTemplateDays(db, defaultTemplate.id, defaultTemplate.days);
      return;
    }

    for (final row in dayRows) {
      final dayId = row['id'] as int;
      final templateId =
          (row['template_id'] as String?) ?? kDefaultRoutineTemplateId;
      final dayNumber = row['day_number'] as int;

      final countRows = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM routine_exercises WHERE routine_day_id = ?',
        [dayId],
      );
      final count = (countRows.first['cnt'] as int?) ?? 0;
      if (count > 0) continue;

      final template = routineTemplateById(templateId);
      SeedRoutineDay? seedDay;
      for (final d in template.days) {
        if (d.dayNumber == dayNumber) {
          seedDay = d;
          break;
        }
      }
      if (seedDay == null) continue;

      for (var i = 0; i < seedDay.exercises.length; i++) {
        final ex = seedDay.exercises[i];
        final exId = await db.insert('routine_exercises', {
          'routine_day_id': dayId,
          'order_index': i,
          'name': ex.name,
          'target_sets': ex.targetSets,
          'target_reps': ex.targetReps,
          'rest_seconds': ex.restSeconds,
          'technical_notes': ex.technicalNotes,
          'is_superset': ex.isSuperset ? 1 : 0,
          'is_drop_set_last': ex.isDropSetLast ? 1 : 0,
        });
        for (final variant in ex.variants) {
          await db.insert('exercise_variants', {
            'routine_exercise_id': exId,
            'name': variant.name,
            'notes': variant.notes,
          });
        }
      }
    }
  }

  Future<String> getActiveRoutineTemplateId() async {
    final stored = await getSetting(kActiveRoutineTemplateKey);
    if (stored == null || stored.isEmpty) return kDefaultRoutineTemplateId;
    return stored;
  }

  Future<void> switchRoutineTemplate(
    RoutineTemplate template, {
    int initialSyncedDay = 1,
  }) async {
    final db = await database;
    final clampedDay = initialSyncedDay.clamp(
      1,
      template.days.isEmpty ? 1 : template.days.length,
    );
    await db.transaction((txn) async {
      final existing = await txn.query(
        'routine_days',
        columns: ['id'],
        where: 'template_id = ?',
        whereArgs: [template.id],
        limit: 1,
      );
      if (existing.isEmpty) {
        await _insertTemplateDays(txn, template.id, template.days);
      }
      await txn.insert(
        'app_settings',
        {'key': kActiveRoutineTemplateKey, 'value': template.id},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        {'key': 'active_routine_template_name', 'value': template.name},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        {'key': 'active_routine_template_tag', 'value': template.shortTag},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        {'key': 'synced_routine_day_number', 'value': '$clampedDay'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> _insertTemplateDays(
    DatabaseExecutor txn,
    String templateId,
    List<SeedRoutineDay> days,
  ) async {
    for (final day in days) {
      final dayId = await txn.insert('routine_days', {
        'template_id': templateId,
        'day_number': day.dayNumber,
        'title': day.title,
        'focus': day.focus,
        'cardio_finisher': day.cardioFinisher,
      });

      for (var i = 0; i < day.exercises.length; i++) {
        final ex = day.exercises[i];
        final exId = await txn.insert('routine_exercises', {
          'routine_day_id': dayId,
          'order_index': i,
          'name': ex.name,
          'target_sets': ex.targetSets,
          'target_reps': ex.targetReps,
          'rest_seconds': ex.restSeconds,
          'technical_notes': ex.technicalNotes,
          'is_superset': ex.isSuperset ? 1 : 0,
          'is_drop_set_last': ex.isDropSetLast ? 1 : 0,
        });

        for (final variant in ex.variants) {
          await txn.insert('exercise_variants', {
            'routine_exercise_id': exId,
            'name': variant.name,
            'notes': variant.notes,
          });
        }
      }
    }
  }

  Future<void> _createSettingsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await db.delete('app_settings', where: 'key = ?', whereArgs: [key]);
      return;
    }
    await db.insert(
      'app_settings',
      {'key': key, 'value': trimmed},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE routine_days (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        template_id TEXT NOT NULL DEFAULT '$kDefaultRoutineTemplateId',
        day_number INTEGER NOT NULL,
        title TEXT NOT NULL,
        focus TEXT NOT NULL,
        cardio_finisher TEXT,
        UNIQUE(template_id, day_number)
      )
    ''');

    await db.execute('''
      CREATE TABLE routine_exercises (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        routine_day_id INTEGER NOT NULL,
        order_index INTEGER NOT NULL,
        name TEXT NOT NULL,
        target_sets INTEGER NOT NULL,
        target_reps TEXT NOT NULL,
        rest_seconds INTEGER NOT NULL DEFAULT 90,
        technical_notes TEXT,
        is_superset INTEGER NOT NULL DEFAULT 0,
        is_drop_set_last INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (routine_day_id) REFERENCES routine_days(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE exercise_variants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        routine_exercise_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (routine_exercise_id) REFERENCES routine_exercises(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE workout_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        routine_day_id INTEGER NOT NULL,
        started_at TEXT NOT NULL,
        completed_at TEXT,
        notes TEXT,
        cardio_completed INTEGER NOT NULL DEFAULT 0,
        cardio_notes TEXT,
        FOREIGN KEY (routine_day_id) REFERENCES routine_days(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE workout_set_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id INTEGER NOT NULL,
        routine_exercise_id INTEGER NOT NULL,
        executed_exercise_name TEXT NOT NULL,
        variant_id INTEGER,
        set_number INTEGER NOT NULL,
        weight REAL NOT NULL DEFAULT 0,
        unit TEXT NOT NULL DEFAULT 'kg',
        reps INTEGER NOT NULL DEFAULT 0,
        completed INTEGER NOT NULL DEFAULT 0,
        exercise_notes TEXT,
        logged_at TEXT NOT NULL,
        UNIQUE(session_id, routine_exercise_id, set_number),
        FOREIGN KEY (session_id) REFERENCES workout_sessions(id) ON DELETE CASCADE,
        FOREIGN KEY (routine_exercise_id) REFERENCES routine_exercises(id) ON DELETE CASCADE,
        FOREIGN KEY (variant_id) REFERENCES exercise_variants(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE meals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date_key TEXT NOT NULL,
        meal_type TEXT NOT NULL,
        photo_path TEXT,
        notes TEXT,
        coach_feedback TEXT,
        logged_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE meal_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        meal_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        estimated_quantity TEXT NOT NULL,
        grams REAL,
        confidence TEXT NOT NULL DEFAULT 'alta',
        calories INTEGER NOT NULL,
        protein_g REAL NOT NULL,
        carbs_g REAL NOT NULL,
        fat_g REAL NOT NULL,
        FOREIGN KEY (meal_id) REFERENCES meals(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE frequent_foods (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        default_quantity TEXT NOT NULL,
        grams REAL,
        calories INTEGER NOT NULL,
        protein_g REAL NOT NULL,
        carbs_g REAL NOT NULL,
        fat_g REAL NOT NULL,
        use_count INTEGER NOT NULL DEFAULT 1,
        last_used_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE body_weight_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date_key TEXT NOT NULL UNIQUE,
        weight_kg REAL NOT NULL,
        recorded_at TEXT NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_steps_logs (
        date_key TEXT PRIMARY KEY,
        steps INTEGER NOT NULL DEFAULT 0,
        goal INTEGER NOT NULL DEFAULT 10000,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE user_goals (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        protein_goal_g REAL NOT NULL,
        calories_goal INTEGER NOT NULL,
        carbs_goal_g REAL NOT NULL,
        fat_goal_g REAL NOT NULL,
        daily_steps_goal INTEGER NOT NULL
      )
    ''');

    // Índices para consultas rápidas de historial, PRs y nutrición diaria
    await db.execute(
      'CREATE INDEX idx_set_logs_exercise ON workout_set_logs(routine_exercise_id, logged_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_meals_date_key ON meals(date_key, logged_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_meal_items_meal_id ON meal_items(meal_id)',
    );

    await _createSettingsTable(db);
    await _seedInitialData(db);
  }

  Future<void> _seedInitialData(Database db) async {
    await db.transaction((txn) async {
      // 1. Precarga de rutina de 5 días con variantes y cardio finishers
      for (final day in kDefaultFiveDayRoutine) {
        final dayId = await txn.insert('routine_days', {
          'day_number': day.dayNumber,
          'title': day.title,
          'focus': day.focus,
          'cardio_finisher': day.cardioFinisher,
        });

        for (var i = 0; i < day.exercises.length; i++) {
          final ex = day.exercises[i];
          final exerciseId = await txn.insert('routine_exercises', {
            'routine_day_id': dayId,
            'order_index': i,
            'name': ex.name,
            'target_sets': ex.targetSets,
            'target_reps': ex.targetReps,
            'rest_seconds': ex.restSeconds,
            'technical_notes': ex.technicalNotes,
            'is_superset': ex.isSuperset ? 1 : 0,
            'is_drop_set_last': ex.isDropSetLast ? 1 : 0,
          });

          for (final variant in ex.variants) {
            await txn.insert('exercise_variants', {
              'routine_exercise_id': exerciseId,
              'name': variant.name,
              'notes': variant.notes,
            });
          }
        }
      }

      // 2. Metas por defecto para perfil ~94.2 kg (recomposición corporal)
      await txn.insert('user_goals', {
        'id': 1,
        'protein_goal_g': AppConstants.defaultProteinGoalG,
        'calories_goal': AppConstants.defaultCaloriesGoal,
        'carbs_goal_g': AppConstants.defaultCarbsGoalG,
        'fat_goal_g': AppConstants.defaultFatGoalG,
        'daily_steps_goal': AppConstants.defaultDailyStepsGoal,
      });

      // 3. Peso inicial de referencia
      final now = DateTime.now();
      await txn.insert('body_weight_logs', {
        'date_key': AppDateUtils.toDateKey(now),
        'weight_kg': AppConstants.defaultBodyWeightKg,
        'recorded_at': now.toIso8601String(),
        'notes': 'Peso inicial de recomposición corporal',
      });
    });
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
