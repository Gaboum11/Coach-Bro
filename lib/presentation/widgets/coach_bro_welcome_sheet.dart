import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import '../../domain/models/user_onboarding_models.dart';
import 'coach_bro_banner.dart';
import 'gymbro_floating_modal.dart';

/// Asistente interactivo de 5 pasos donde GymBro se interpone al inicio:
/// 1) Bienvenida
/// 2) Datos biométricos (edad, estatura, peso, sexo, días/semana)
/// 3) Objetivo + cálculo nutricional en vivo (Mifflin-St Jeor)
/// 4) Selección visual de máquinas/equipo con ilustraciones Nano Banana 3
/// 5) Plan diseñado a tu medida + sincronización del día de hoy.
class CoachBroWelcomeSheet extends StatefulWidget {
  const CoachBroWelcomeSheet({
    super.key,
    this.initialDayNumber = 1,
    this.initialWeightKg = 80.0,
    this.onSyncDay,
    this.onCompletePlan,
  });

  final int initialDayNumber;
  final double initialWeightKg;
  final ValueChanged<int>? onSyncDay;
  final Future<void> Function(UserOnboardingResult result)? onCompletePlan;

  static Future<void> show(
    BuildContext context, {
    int initialDayNumber = 1,
    double initialWeightKg = 80.0,
    ValueChanged<int>? onSyncDay,
    Future<void> Function(UserOnboardingResult result)? onCompletePlan,
    bool barrierDismissible = true,
  }) {
    return showGymBroFloatingModal<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (_) => CoachBroWelcomeSheet(
        initialDayNumber: initialDayNumber,
        initialWeightKg: initialWeightKg,
        onSyncDay: onSyncDay,
        onCompletePlan: onCompletePlan,
      ),
    );
  }

  @override
  State<CoachBroWelcomeSheet> createState() => _CoachBroWelcomeSheetState();
}

class _CoachBroWelcomeSheetState extends State<CoachBroWelcomeSheet> {
  static const int _totalSteps = 5;

  int _step = 0;
  UserSex _sex = UserSex.male;
  int _age = 24;
  double _heightCm = 175;
  late double _weightKg;
  int _daysPerWeek = 5;
  DailyActivityLevel _activityLevel = DailyActivityLevel.sedentary;
  FitnessGoal _goal = FitnessGoal.recomp;
  final Set<GymEquipment> _selectedEquipment = GymEquipment.values.toSet();
  late int _selectedDay;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _weightKg = widget.initialWeightKg.clamp(45.0, 180.0).roundToDouble();
    _selectedDay = widget.initialDayNumber.clamp(1, 5);
  }

  NutritionPlanResult get _nutritionPlan => NutritionPlanCalculator.calculate(
    age: _age,
    heightCm: _heightCm,
    weightKg: _weightKg,
    sex: _sex,
    daysPerWeek: _daysPerWeek,
    goal: _goal,
    activityLevel: _activityLevel,
  );

  PersonalizedRoutineResult get _routineResult =>
      PersonalizedRoutineBuilder.build(
        daysPerWeek: _daysPerWeek,
        goal: _goal,
        availableEquipment: _selectedEquipment,
      );

  Future<void> _finishPlan() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final routine = _routineResult;
      final clampedDay = _selectedDay.clamp(1, routine.template.days.length);
      final result = UserOnboardingResult(
        age: _age,
        heightCm: _heightCm,
        weightKg: _weightKg,
        sex: _sex,
        daysPerWeek: _daysPerWeek,
        activityLevel: _activityLevel,
        goal: _goal,
        availableEquipment: Set<GymEquipment>.from(_selectedEquipment),
        nutritionPlan: _nutritionPlan,
        routineResult: routine,
        selectedTodayDayNumber: clampedDay,
      );

      if (widget.onCompletePlan != null) {
        await widget.onCompletePlan!(result);
      } else {
        widget.onSyncDay?.call(clampedDay);
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Indicador de pasos arriba
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _totalSteps; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _step ? 22 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i <= _step
                      ? const Color(0xFF1E2226)
                      : AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(
            key: ValueKey(_step),
            child: switch (_step) {
              0 => _buildWelcomeStep(),
              1 => _buildBiometricsStep(),
              2 => _buildGoalAndMacrosStep(),
              3 => _buildEquipmentStep(),
              _ => _buildPlanSummaryStep(),
            },
          ),
        ),

        const SizedBox(height: 18),

        // CTA Principal
        GymBroModalPrimaryButton(
          label: _saving
              ? 'Guardando tu plan...'
              : switch (_step) {
                  0 => 'Diseñar mi plan',
                  1 => 'Calcular mis macros',
                  2 => 'Elegir mis máquinas',
                  3 => 'Generar mi rutina',
                  _ => '¡Activar mi plan!',
                },
          onPressed: () {
            if (_saving) return;
            HapticFeedback.selectionClick();
            if (_step < _totalSteps - 1) {
              setState(() {
                _step++;
                if (_step == _totalSteps - 1) {
                  final maxDays = _routineResult.template.days.length;
                  if (_selectedDay > maxDays) _selectedDay = 1;
                }
              });
            } else {
              _finishPlan();
            }
          },
        ),
        const SizedBox(height: 6),

        // Acciones secundarias (Atrás / Omitir)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_step > 0)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: _saving ? null : () => setState(() => _step--),
                child: const Text('Atrás'),
              ),
            if (_step < _totalSteps - 1)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textMuted,
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: const Text('Omitir recorrido'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildWelcomeStep() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GymBroStage(
          size: 148,
          child: CoachBroAvatar(
            mood: CoachBroMood.greeting,
            size: 138,
            frameless: true,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          '¡Hola! Soy GymBro',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'En 1 minuto calculo tus calorías y proteína como nutricionista, me muestras qué máquinas tienes en tu gym y diseño tu rutina ideal.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildBiometricsStep() {
    final weightLb = (_weightKg * 2.20462).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GymBroStage(
          size: 92,
          child: CoachBroAvatar(
            mood: CoachBroMood.whistle,
            size: 86,
            frameless: true,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Cuéntame sobre ti',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Uso tus datos para calcular tu gasto energético exacto.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 14),

        // Selector de sexo
        Row(
          children: [
            for (final sex in UserSex.values)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: sex == UserSex.male ? 6 : 0,
                    left: sex == UserSex.female ? 6 : 0,
                  ),
                  child: _SelectPill(
                    label: sex.label,
                    selected: _sex == sex,
                    onTap: () => setState(() => _sex = sex),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Edad, Estatura, Peso con botones +/- limpios
        _MetricStepperTile(
          label: 'Edad',
          valueLabel: '$_age años',
          onDecrement: () => setState(() => _age = (_age - 1).clamp(14, 80)),
          onIncrement: () => setState(() => _age = (_age + 1).clamp(14, 80)),
        ),
        const SizedBox(height: 8),
        _MetricStepperTile(
          label: 'Estatura',
          valueLabel: '${_heightCm.toInt()} cm',
          onDecrement: () =>
              setState(() => _heightCm = (_heightCm - 1).clamp(140, 220)),
          onIncrement: () =>
              setState(() => _heightCm = (_heightCm + 1).clamp(140, 220)),
        ),
        const SizedBox(height: 8),
        _MetricStepperTile(
          label: 'Peso actual',
          valueLabel: '${_weightKg.toStringAsFixed(0)} kg · $weightLb lb',
          onDecrement: () =>
              setState(() => _weightKg = (_weightKg - 1).clamp(40, 180)),
          onIncrement: () =>
              setState(() => _weightKg = (_weightKg + 1).clamp(40, 180)),
        ),
        const SizedBox(height: 12),

        // Días por semana
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '¿Cuántos días entrenas por semana?',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final days in [3, 4, 5, 6])
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: days == 6 ? 0 : 6),
                  child: _SelectPill(
                    label: '$days días',
                    selected: _daysPerWeek == days,
                    onTap: () => setState(() => _daysPerWeek = days),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Nivel de actividad diaria fuera del gym (NEAT)
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Tu actividad diaria fuera del gym',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 7,
          mainAxisSpacing: 7,
          childAspectRatio: 2.45,
          children: [
            for (final level in DailyActivityLevel.values)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _activityLevel = level);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _activityLevel == level
                        ? const Color(0xFF1E2226)
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        level.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _activityLevel == level
                              ? Colors.white
                              : AppColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        level.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _activityLevel == level
                              ? Colors.white70
                              : AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildGoalAndMacrosStep() {
    final plan = _nutritionPlan;
    final goals = plan.goals;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GymBroStage(
          size: 88,
          child: CoachBroAvatar(
            mood: CoachBroMood.nutrition,
            size: 82,
            frameless: true,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Tu objetivo y macros',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 10),

        for (final g in FitnessGoal.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _goal = g);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _goal == g
                      ? const Color(0xFF1E2226)
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.label,
                            style: TextStyle(
                              color: _goal == g
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            g.subtitle,
                            style: TextStyle(
                              color: _goal == g
                                  ? Colors.white70
                                  : AppColors.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _goal == g
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: _goal == g ? Colors.white : AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),

        const SizedBox(height: 6),

        // Tarjeta de cálculo nutricionista en vivo
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F8FA),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TU PLAN NUTRICIONAL DIARIO',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    'TDEE ${plan.tdee} kcal',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _MacroMiniStat(
                    value: '${goals.caloriesGoal}',
                    label: 'kcal',
                    emphasized: true,
                  ),
                  _MacroMiniStat(
                    value: '${goals.proteinGoalG.toInt()}g',
                    label: 'Proteína',
                    emphasized: true,
                  ),
                  _MacroMiniStat(
                    value: '${goals.carbsGoalG.toInt()}g',
                    label: 'Carbs',
                  ),
                  _MacroMiniStat(
                    value: '${goals.fatGoalG.toInt()}g',
                    label: 'Grasas',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                plan.coachSummary,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEquipmentStep() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GymBroStage(
          size: 78,
          child: CoachBroAvatar(
            mood: CoachBroMood.hype,
            size: 74,
            frameless: true,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          '¿Qué máquinas tienes?',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Identifica tu equipo por imagen. Adaptaré automáticamente cada ejercicio a lo que marques.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.5,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 10),

        // Atajos rápidos
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _MiniActionChip(
              label: 'Gym completo',
              onTap: () => setState(
                () => _selectedEquipment.addAll(GymEquipment.values),
              ),
            ),
            const SizedBox(width: 8),
            _MiniActionChip(
              label: 'Solo mancuernas',
              onTap: () => setState(() {
                _selectedEquipment
                  ..clear()
                  ..add(GymEquipment.dumbbells);
              }),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Grid visual 2 columnas con imágenes reales Nano Banana 3
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: GymEquipment.values.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.18,
          ),
          itemBuilder: (context, index) {
            final equip = GymEquipment.values[index];
            final selected = _selectedEquipment.contains(equip);
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (selected && _selectedEquipment.length > 1) {
                    _selectedEquipment.remove(equip);
                  } else {
                    _selectedEquipment.add(equip);
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFFF3F6F0) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFF1E2226)
                        : AppColors.border,
                    width: selected ? 1.8 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset(
                                equip.assetPath,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.fitness_center_rounded,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 0,
                            right: 0,
                            child: Icon(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 18,
                              color: selected
                                  ? const Color(0xFF1E2226)
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      equip.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                    Text(
                      equip.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPlanSummaryStep() {
    final plan = _nutritionPlan;
    final routine = _routineResult;
    final days = routine.template.days;
    final currentSelected = _selectedDay.clamp(1, days.length);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GymBroStage(
          size: 106,
          child: CoachBroAvatar(
            mood: CoachBroMood.celebrate,
            size: 98,
            frameless: true,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '¡Tu plan está listo!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 10),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2226),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                routine.template.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                routine.summaryNote,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _DarkBadge('${plan.goals.caloriesGoal} kcal/día'),
                  _DarkBadge('${plan.goals.proteinGoalG.toInt()}g proteína'),
                  _DarkBadge('${plan.goals.dailyStepsGoal} pasos'),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '¿Qué día de tu rutina entrenas hoy?',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          alignment: WrapAlignment.center,
          children: [
            for (final day in days)
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedDay = day.dayNumber);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: currentSelected == day.dayNumber
                        ? const Color(0xFF1E2226)
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    day.title,
                    style: TextStyle(
                      color: currentSelected == day.dayNumber
                          ? Colors.white
                          : AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SelectPill extends StatelessWidget {
  const _SelectPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1E2226) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MetricStepperTile extends StatelessWidget {
  const _MetricStepperTile({
    required this.label,
    required this.valueLabel,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final String valueLabel;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  valueLabel,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          _CircleStepButton(icon: Icons.remove_rounded, onTap: onDecrement),
          const SizedBox(width: 8),
          _CircleStepButton(icon: Icons.add_rounded, onTap: onIncrement),
        ],
      ),
    );
  }
}

class _CircleStepButton extends StatelessWidget {
  const _CircleStepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 18, color: AppColors.textPrimary),
      ),
    );
  }
}

class _MacroMiniStat extends StatelessWidget {
  const _MacroMiniStat({
    required this.value,
    required this.label,
    this.emphasized = false,
  });

  final String value;
  final String label;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: emphasized ? 16 : 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniActionChip extends StatelessWidget {
  const _MiniActionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _DarkBadge extends StatelessWidget {
  const _DarkBadge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
