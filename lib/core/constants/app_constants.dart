/// Constantes por defecto calibradas para recomposición corporal (~94.2 kg).
class AppConstants {
  const AppConstants._();

  static const String appName = 'GymRat Tracker';

  // Perfil y metas por defecto
  static const double defaultBodyWeightKg = 94.2;
  static const double defaultProteinGoalG = 180.0;
  static const int defaultCaloriesGoal = 2350;
  static const double defaultCarbsGoalG = 230.0;
  static const double defaultFatGoalG = 75.0;
  static const int defaultDailyStepsGoal = 10000;

  // Opciones rápidas de temporizador de descanso (en segundos)
  static const List<int> restTimerPresets = [60, 90, 120];
  static const int defaultRestSeconds = 90;

  // Factor de conversión kg <-> lb
  static const double kgToLbFactor = 2.2046226218;
}
