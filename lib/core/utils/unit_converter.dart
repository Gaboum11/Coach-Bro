import '../constants/app_constants.dart';

enum WeightUnit { kg, lb }

extension WeightUnitX on WeightUnit {
  String get label => this == WeightUnit.kg ? 'kg' : 'lb';

  static WeightUnit fromString(String value) {
    return value.toLowerCase() == 'lb' ? WeightUnit.lb : WeightUnit.kg;
  }
}

class UnitConverter {
  const UnitConverter._();

  static double kgToLb(double kg) => kg * AppConstants.kgToLbFactor;

  static double lbToKg(double lb) => lb / AppConstants.kgToLbFactor;

  static double convert(double value, WeightUnit from, WeightUnit to) {
    if (from == to) return value;
    return from == WeightUnit.kg ? kgToLb(value) : lbToKg(value);
  }

  static String formatWeight(double value, WeightUnit unit) {
    final formatted = value % 1 == 0
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return '$formatted ${unit.label}';
  }
}
