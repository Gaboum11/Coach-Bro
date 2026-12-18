import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Controla la interacción con Coach Bro (ciclo de tips al tocar la mascota
/// y última variante seleccionada para reacción inmediata en entrenamiento).
class CoachBroInteractionState {
  const CoachBroInteractionState({
    this.dashboardTapCount = 0,
    this.routineTapCount = 0,
    this.workoutTapCount = 0,
    this.nutritionTapCount = 0,
    this.progressTapCount = 0,
    this.lastSwitchedVariantName,
    this.hasSeenWelcome = false,
  });

  final int dashboardTapCount;
  final int routineTapCount;
  final int workoutTapCount;
  final int nutritionTapCount;
  final int progressTapCount;
  final String? lastSwitchedVariantName;
  final bool hasSeenWelcome;

  CoachBroInteractionState copyWith({
    int? dashboardTapCount,
    int? routineTapCount,
    int? workoutTapCount,
    int? nutritionTapCount,
    int? progressTapCount,
    String? lastSwitchedVariantName,
    bool clearVariant = false,
    bool? hasSeenWelcome,
  }) {
    return CoachBroInteractionState(
      dashboardTapCount: dashboardTapCount ?? this.dashboardTapCount,
      routineTapCount: routineTapCount ?? this.routineTapCount,
      workoutTapCount: workoutTapCount ?? this.workoutTapCount,
      nutritionTapCount: nutritionTapCount ?? this.nutritionTapCount,
      progressTapCount: progressTapCount ?? this.progressTapCount,
      lastSwitchedVariantName: clearVariant
          ? null
          : (lastSwitchedVariantName ?? this.lastSwitchedVariantName),
      hasSeenWelcome: hasSeenWelcome ?? this.hasSeenWelcome,
    );
  }
}

class CoachBroInteractionNotifier extends Notifier<CoachBroInteractionState> {
  @override
  CoachBroInteractionState build() => const CoachBroInteractionState();

  void pokeDashboard() {
    state = state.copyWith(dashboardTapCount: state.dashboardTapCount + 1);
  }

  void pokeRoutine() {
    state = state.copyWith(routineTapCount: state.routineTapCount + 1);
  }

  void pokeWorkout() {
    state = state.copyWith(
      workoutTapCount: state.workoutTapCount + 1,
      clearVariant: true,
    );
  }

  void pokeNutrition() {
    state = state.copyWith(nutritionTapCount: state.nutritionTapCount + 1);
  }

  void pokeProgress() {
    state = state.copyWith(progressTapCount: state.progressTapCount + 1);
  }

  void announceVariantSwitch(String? variantName) {
    state = state.copyWith(
      lastSwitchedVariantName: variantName,
      clearVariant: variantName == null,
      workoutTapCount: 0,
    );
  }

  void markWelcomeSeen() {
    state = state.copyWith(hasSeenWelcome: true);
  }
}

final coachBroInteractionProvider =
    NotifierProvider<CoachBroInteractionNotifier, CoachBroInteractionState>(
      CoachBroInteractionNotifier.new,
    );
