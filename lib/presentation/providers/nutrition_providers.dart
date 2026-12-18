import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_utils.dart';
import '../../data/services/firestore_nutrition_sync_service.dart';
import '../../data/services/gemini_nutrition_service.dart';
import '../../domain/models/nutrition_models.dart';
import 'database_provider.dart';

final firestoreSyncServiceProvider = Provider<FirestoreNutritionSyncService>((
  ref,
) {
  return const FirestoreNutritionSyncService();
});

class CloudSyncNotifier extends Notifier<CloudSyncStatus> {
  @override
  CloudSyncStatus build() {
    final service = ref.watch(firestoreSyncServiceProvider);
    return CloudSyncStatus(
      firebaseReady: service.isFirebaseInitialized,
      user: service.currentUser,
    );
  }

  Future<void> signInWithGoogleAndSync() async {
    final service = ref.read(firestoreSyncServiceProvider);
    if (!service.isFirebaseInitialized) {
      state = state.copyWith(
        errorMessage: 'Firebase solo está disponible en Android/Web.',
      );
      return;
    }
    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      final user = await service.signInWithGoogle();
      if (user == null) {
        state = state.copyWith(isSyncing: false);
        return;
      }
      state = state.copyWith(user: user);
      await syncNow();
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        errorMessage: 'No se pudo iniciar sesión con Google: $e',
      );
    }
  }

  Future<void> syncNow() async {
    final service = ref.read(firestoreSyncServiceProvider);
    final user = service.currentUser;
    if (user == null) return;

    state = state.copyWith(isSyncing: true, clearError: true, user: user);
    try {
      final repo = ref.read(nutritionRepositoryProvider);
      final count = await service.syncRecentMeals(repo);
      ref.invalidate(dailyNutritionProvider);
      ref.invalidate(weeklyNutritionHistoryProvider);
      ref.invalidate(nutritionGoalsProvider);
      state = state.copyWith(
        isSyncing: false,
        lastSyncedAt: DateTime.now(),
        syncedMealsCount: count,
      );
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        errorMessage: 'Error sincronizando con Firebase: $e',
      );
    }
  }

  Future<void> signOut() async {
    final service = ref.read(firestoreSyncServiceProvider);
    await service.signOut();
    state = state.copyWith(clearUser: true, clearError: true, isSyncing: false);
  }
}

final cloudSyncProvider =
    NotifierProvider<CloudSyncNotifier, CloudSyncStatus>(
      CloudSyncNotifier.new,
    );

class SelectedNutritionDateNotifier extends Notifier<String> {
  @override
  String build() => AppDateUtils.todayKey();

  void setDate(String dateKey) => state = dateKey;
}

final selectedNutritionDateProvider =
    NotifierProvider<SelectedNutritionDateNotifier, String>(
      SelectedNutritionDateNotifier.new,
    );

final dailyNutritionProvider = FutureProvider<DailyNutritionSummary>((
  ref,
) async {
  final dateKey = ref.watch(selectedNutritionDateProvider);
  return ref.watch(nutritionRepositoryProvider).getDailySummary(dateKey);
});

/// Historial de los últimos 7 días (en orden cronológico hasta hoy) desde SQLite.
final weeklyNutritionHistoryProvider =
    FutureProvider<List<DailyNutritionSummary>>((ref) async {
      final repo = ref.watch(nutritionRepositoryProvider);
      final now = DateTime.now();
      final results = <DailyNutritionSummary>[];
      for (var i = 6; i >= 0; i--) {
        final date = now.subtract(Duration(days: i));
        final key = AppDateUtils.toDateKey(date);
        results.add(await repo.getDailySummary(key));
      }
      return results;
    });

final frequentFoodsProvider = FutureProvider<List<FrequentFood>>((ref) async {
  return ref.watch(nutritionRepositoryProvider).getFrequentFoods();
});

final nutritionGoalsProvider = FutureProvider<NutritionGoals>((ref) async {
  return ref.watch(nutritionRepositoryProvider).getGoals();
});

class NutritionController {
  NutritionController(this._ref);

  final Ref _ref;

  Future<void> saveMeal(Meal meal, {bool saveToFrequent = true}) async {
    final savedId = await _ref
        .read(nutritionRepositoryProvider)
        .saveMeal(meal, saveToFrequentFoods: saveToFrequent);
    _ref.invalidate(dailyNutritionProvider);
    _ref.invalidate(weeklyNutritionHistoryProvider);
    _ref.invalidate(frequentFoodsProvider);

    final sync = _ref.read(firestoreSyncServiceProvider);
    if (sync.currentUser != null) {
      unawaited(
        sync
            .pushMeal(
              Meal(
                id: savedId,
                dateKey: meal.dateKey,
                mealType: meal.mealType,
                photoPath: meal.photoPath,
                notes: meal.notes,
                coachFeedback: meal.coachFeedback,
                loggedAt: meal.loggedAt,
                items: meal.items,
              ),
            )
            .catchError((_) {}),
      );
    }
  }

  Future<void> quickAddFrequentFood({
    required FrequentFood food,
    required MealType mealType,
  }) async {
    final dateKey = _ref.read(selectedNutritionDateProvider);
    final meal = Meal(
      dateKey: dateKey,
      mealType: mealType,
      notes: 'Registro rápido desde Alimentos Frecuentes',
      loggedAt: DateTime.now(),
      items: [food.toMealItem()],
    );
    await saveMeal(meal, saveToFrequent: true);
  }

  Future<void> deleteMeal(int mealId) async {
    await _ref.read(nutritionRepositoryProvider).deleteMeal(mealId);
    _ref.invalidate(dailyNutritionProvider);
    _ref.invalidate(weeklyNutritionHistoryProvider);

    final sync = _ref.read(firestoreSyncServiceProvider);
    if (sync.currentUser != null) {
      unawaited(sync.deleteMealByLocalId(mealId).catchError((_) {}));
    }
  }

  Future<void> updateGoals(NutritionGoals goals) async {
    await _ref.read(nutritionRepositoryProvider).updateGoals(goals);
    _ref.invalidate(nutritionGoalsProvider);
    _ref.invalidate(dailyNutritionProvider);
    _ref.invalidate(weeklyNutritionHistoryProvider);

    final sync = _ref.read(firestoreSyncServiceProvider);
    if (sync.currentUser != null) {
      unawaited(sync.pushGoals(goals).catchError((_) {}));
    }
  }
}

final nutritionControllerProvider = Provider<NutritionController>((ref) {
  return NutritionController(ref);
});

enum MealScanStep { capture, reviewing }

class MealScanState {
  const MealScanState({
    this.step = MealScanStep.capture,
    this.mealType = MealType.lunch,
    this.imagePath,
    this.imageBytes,
    this.imageMimeType = 'image/jpeg',
    this.initialTextContext = '',
    this.isAnalyzing = false,
    this.isRefining = false,
    this.isSaving = false,
    this.errorMessage,
    this.isOfflineError = false,
    this.analysis,
    this.selectedAnswers = const {},
    this.freeTextClarification = '',
    this.editableItems = const [],
    this.coachFeedback = '',
  });

  final MealScanStep step;
  final MealType mealType;
  final String? imagePath;
  final Uint8List? imageBytes;
  final String imageMimeType;
  final String initialTextContext;
  final bool isAnalyzing;
  final bool isRefining;
  final bool isSaving;
  final String? errorMessage;
  final bool isOfflineError;
  final AiNutritionAnalysis? analysis;
  final Map<String, String> selectedAnswers;
  final String freeTextClarification;
  final List<MealItem> editableItems;
  final String coachFeedback;

  int get totalCalories => editableItems.fold(0, (s, i) => s + i.calories);
  double get totalProteinG => editableItems.fold(0.0, (s, i) => s + i.proteinG);
  double get totalCarbsG => editableItems.fold(0.0, (s, i) => s + i.carbsG);
  double get totalFatG => editableItems.fold(0.0, (s, i) => s + i.fatG);

  MealScanState copyWith({
    MealScanStep? step,
    MealType? mealType,
    String? imagePath,
    bool clearImage = false,
    Uint8List? imageBytes,
    String? imageMimeType,
    String? initialTextContext,
    bool? isAnalyzing,
    bool? isRefining,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    bool? isOfflineError,
    AiNutritionAnalysis? analysis,
    bool clearAnalysis = false,
    Map<String, String>? selectedAnswers,
    String? freeTextClarification,
    List<MealItem>? editableItems,
    String? coachFeedback,
  }) {
    return MealScanState(
      step: step ?? this.step,
      mealType: mealType ?? this.mealType,
      imagePath: clearImage ? null : (imagePath ?? this.imagePath),
      imageBytes: clearImage ? null : (imageBytes ?? this.imageBytes),
      imageMimeType: imageMimeType ?? this.imageMimeType,
      initialTextContext: initialTextContext ?? this.initialTextContext,
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      isRefining: isRefining ?? this.isRefining,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOfflineError: isOfflineError ?? this.isOfflineError,
      analysis: clearAnalysis ? null : (analysis ?? this.analysis),
      selectedAnswers: selectedAnswers ?? this.selectedAnswers,
      freeTextClarification:
          freeTextClarification ?? this.freeTextClarification,
      editableItems: editableItems ?? this.editableItems,
      coachFeedback: coachFeedback ?? this.coachFeedback,
    );
  }
}

class MealScanNotifier extends Notifier<MealScanState> {
  @override
  MealScanState build() => const MealScanState();

  void reset({MealType? defaultMealType}) {
    state = MealScanState(mealType: defaultMealType ?? _guessMealTypeByHour());
  }

  void setMealType(MealType type) {
    state = state.copyWith(mealType: type);
  }

  void setInitialTextContext(String text) {
    state = state.copyWith(initialTextContext: text, clearError: true);
  }

  Future<void> setImageFromFilePath(String path) async {
    final file = File(path);
    final bytes = await file.readAsBytes();
    final lower = path.toLowerCase();
    final mime = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg';
    state = state.copyWith(
      imagePath: path,
      imageBytes: bytes,
      imageMimeType: mime,
      clearError: true,
    );
  }

  void clearImage() {
    state = state.copyWith(clearImage: true);
  }

  /// Paso 1: Envía foto y/o texto a Gemini para análisis estructurado.
  Future<void> analyzeWithGemini() async {
    state = state.copyWith(
      isAnalyzing: true,
      clearError: true,
      isOfflineError: false,
    );

    try {
      final service = ref.read(geminiNutritionServiceProvider);
      final result = await service.analyzeMeal(
        imageBytes: state.imageBytes,
        imageMimeType: state.imageMimeType,
        userContext: state.initialTextContext,
        mealType: state.mealType,
      );

      state = state.copyWith(
        step: MealScanStep.reviewing,
        isAnalyzing: false,
        analysis: result,
        selectedAnswers: const {},
        freeTextClarification: '',
        editableItems: result.detectedItems.map((i) => i.toMealItem()).toList(),
        coachFeedback: result.coachFeedback,
      );
    } on NutritionAiException catch (e) {
      state = state.copyWith(
        isAnalyzing: false,
        errorMessage: e.message,
        isOfflineError:
            e.type == NutritionAiErrorType.offline ||
            e.type == NutritionAiErrorType.missingApiKey,
      );
    }
  }

  /// Permite continuar en modo manual offline sin llamar a la API.
  void enterManualOfflineMode() {
    state = state.copyWith(
      step: MealScanStep.reviewing,
      clearError: true,
      clearAnalysis: true,
      coachFeedback:
          'Modo manual offline activo. Ajusta o añade ingredientes y guarda tu comida en SQLite.',
    );
  }

  void selectQuickAnswer(String itemId, String answer) {
    final next = Map<String, String>.from(state.selectedAnswers);
    next[itemId] = answer;
    state = state.copyWith(selectedAnswers: next);
  }

  void setFreeTextClarification(String text) {
    state = state.copyWith(freeTextClarification: text);
  }

  /// Paso 2: Reenvía la imagen + respuestas del usuario para recalcular macros exactos.
  Future<void> submitClarifications() async {
    final currentAnalysis = state.analysis;
    if (currentAnalysis == null) return;

    state = state.copyWith(isRefining: true, clearError: true);

    try {
      final service = ref.read(geminiNutritionServiceProvider);
      final refined = await service.refineMealWithClarifications(
        imageBytes: state.imageBytes,
        imageMimeType: state.imageMimeType,
        previousAnalysis: currentAnalysis,
        questionAnswers: state.selectedAnswers,
        freeTextClarification: state.freeTextClarification,
        mealType: state.mealType,
      );

      state = state.copyWith(
        isRefining: false,
        analysis: refined,
        editableItems: refined.detectedItems.map((i) => i.toMealItem()).toList(),
        coachFeedback: refined.coachFeedback,
        selectedAnswers: const {},
        freeTextClarification: '',
      );
    } on NutritionAiException catch (e) {
      state = state.copyWith(
        isRefining: false,
        errorMessage: e.message,
        isOfflineError: e.type == NutritionAiErrorType.offline,
      );
    }
  }

  void updateEditableItem(int index, MealItem updated) {
    final next = List<MealItem>.from(state.editableItems);
    if (index < 0 || index >= next.length) return;
    next[index] = updated;
    state = state.copyWith(editableItems: next);
  }

  void removeEditableItem(int index) {
    final next = List<MealItem>.from(state.editableItems);
    if (index < 0 || index >= next.length) return;
    next.removeAt(index);
    state = state.copyWith(editableItems: next);
  }

  void addEditableItem(MealItem item) {
    state = state.copyWith(
      step: MealScanStep.reviewing,
      editableItems: [...state.editableItems, item],
    );
  }

  /// Paso 3: Guarda la comida y sus ingredientes individuales en SQLite + Alimentos Frecuentes.
  Future<bool> saveConfirmedMeal() async {
    if (state.editableItems.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Agrega al menos un ingrediente antes de guardar.',
      );
      return false;
    }

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      String? persistedPhotoPath;
      if (state.imagePath != null) {
        persistedPhotoPath = await ref
            .read(imageStorageServiceProvider)
            .persistMealImage(state.imagePath!);
      }

      final dateKey = ref.read(selectedNutritionDateProvider);
      final meal = Meal(
        dateKey: dateKey,
        mealType: state.mealType,
        photoPath: persistedPhotoPath,
        notes: state.initialTextContext.trim().isEmpty
            ? null
            : state.initialTextContext.trim(),
        coachFeedback: state.coachFeedback.trim().isEmpty
            ? null
            : state.coachFeedback.trim(),
        loggedAt: DateTime.now(),
        items: state.editableItems,
      );

      await ref
          .read(nutritionControllerProvider)
          .saveMeal(meal, saveToFrequent: true);

      state = state.copyWith(isSaving: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Error al guardar en SQLite: $e',
      );
      return false;
    }
  }

  static MealType _guessMealTypeByHour() {
    final hour = DateTime.now().hour;
    if (hour < 11) return MealType.breakfast;
    if (hour < 15) return MealType.lunch;
    if (hour < 19) return MealType.postWorkout;
    return MealType.dinner;
  }
}

final mealScanProvider = NotifierProvider<MealScanNotifier, MealScanState>(
  MealScanNotifier.new,
);
