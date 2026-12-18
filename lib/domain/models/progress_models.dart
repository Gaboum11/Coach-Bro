class BodyWeightEntry {
  const BodyWeightEntry({
    this.id,
    required this.dateKey,
    required this.weightKg,
    required this.recordedAt,
    this.notes,
  });

  final int? id;
  final String dateKey;
  final double weightKg;
  final DateTime recordedAt;
  final String? notes;
}

class DailyStepsEntry {
  const DailyStepsEntry({
    required this.dateKey,
    required this.steps,
    required this.goal,
    required this.updatedAt,
  });

  final String dateKey;
  final int steps;
  final int goal;
  final DateTime updatedAt;

  double get progress => goal <= 0 ? 0.0 : (steps / goal).clamp(0.0, 1.5);
}
