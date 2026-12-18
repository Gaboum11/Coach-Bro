import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../domain/models/coach_bro_models.dart';
import '../../../domain/models/user_onboarding_models.dart';
import '../../providers/database_provider.dart';
import '../../providers/nutrition_providers.dart';
import '../../providers/progress_providers.dart';
import '../../providers/workout_providers.dart';
import '../../widgets/coach_bro_banner.dart';
import '../../widgets/coach_bro_welcome_sheet.dart';

/// Panel completo de Registro, Cuenta Google/Firebase, Datos Biométricos y
/// Calculadora de Metabolismo / Déficit Calórico (3 pasos + regla 7,700 kcal/kg).
class ProfileAccountScreen extends ConsumerStatefulWidget {
  const ProfileAccountScreen({super.key});

  @override
  ConsumerState<ProfileAccountScreen> createState() =>
      _ProfileAccountScreenState();
}

class _ProfileAccountScreenState extends ConsumerState<ProfileAccountScreen> {
  final _nameController = TextEditingController();
  final _customBmrController = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  UserSex _sex = UserSex.male;
  int _age = 26;
  double _heightCm = 175;
  double _weightKg = 94;
  int _daysPerWeek = 5;
  DailyActivityLevel _activityLevel = DailyActivityLevel.moderate;
  FitnessGoal _goal = FitnessGoal.recomp;
  int _deficitKcal = 500;
  bool _useCustomBmr = false;

  @override
  void initState() {
    super.initState();
    _loadSavedProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _customBmrController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedProfile() async {
    final db = ref.read(appDatabaseProvider);
    final latestWeight = await ref.read(latestBodyWeightProvider.future);
    final savedName = await db.getSetting('user_name');
    final savedAge = int.tryParse(await db.getSetting('user_age') ?? '');
    final savedHeight = double.tryParse(
      await db.getSetting('user_height_cm') ?? '',
    );
    final savedSex = await db.getSetting('user_sex');
    final savedGoal = await db.getSetting('user_goal');
    final savedDays = int.tryParse(
      await db.getSetting('user_days_per_week') ?? '',
    );
    final savedActivity = await db.getSetting('user_activity_level');
    final savedCustomBmr = int.tryParse(
      await db.getSetting('user_custom_bmr') ?? '',
    );
    final savedDeficit = int.tryParse(
      await db.getSetting('user_deficit_kcal') ?? '',
    );

    if (!mounted) return;
    setState(() {
      _nameController.text = savedName ?? '';
      if (savedAge != null) _age = savedAge.clamp(14, 85);
      if (savedHeight != null) _heightCm = savedHeight.clamp(130, 225);
      if (latestWeight != null) {
        _weightKg = latestWeight.weightKg.clamp(40, 200).roundToDouble();
      }
      if (savedSex == UserSex.female.name) _sex = UserSex.female;
      if (savedGoal == FitnessGoal.cut.name) {
        _goal = FitnessGoal.cut;
      } else if (savedGoal == FitnessGoal.bulk.name) {
        _goal = FitnessGoal.bulk;
      }
      if (savedDays != null) _daysPerWeek = savedDays.clamp(3, 6);
      if (savedActivity != null) {
        _activityLevel = DailyActivityLevelX.fromStorage(savedActivity);
      }
      if (savedCustomBmr != null && savedCustomBmr >= 900) {
        _useCustomBmr = true;
        _customBmrController.text = '$savedCustomBmr';
      }
      if (savedDeficit != null) _deficitKcal = savedDeficit.clamp(300, 500);
      _loading = false;
    });
  }

  NutritionPlanResult get _plan {
    final parsedCustom = _useCustomBmr
        ? int.tryParse(_customBmrController.text.trim())
        : null;
    return NutritionPlanCalculator.calculate(
      age: _age,
      heightCm: _heightCm,
      weightKg: _weightKg,
      sex: _sex,
      daysPerWeek: _daysPerWeek,
      goal: _goal,
      activityLevel: _activityLevel,
      customBmr: parsedCustom,
      deficitKcal: _deficitKcal,
    );
  }

  Future<void> _saveProfile() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final plan = _plan;

      await db.setSetting('user_name', _nameController.text.trim());
      await db.setSetting('user_age', '$_age');
      await db.setSetting('user_height_cm', _heightCm.toStringAsFixed(0));
      await db.setSetting('user_sex', _sex.name);
      await db.setSetting('user_goal', _goal.name);
      await db.setSetting('user_days_per_week', '$_daysPerWeek');
      await db.setSetting('user_activity_level', _activityLevel.name);
      await db.setSetting('user_deficit_kcal', '$_deficitKcal');
      await db.setSetting(
        'user_custom_bmr',
        _useCustomBmr ? _customBmrController.text.trim() : '',
      );

      await ref.read(nutritionControllerProvider).updateGoals(plan.goals);
      await ref
          .read(progressControllerProvider)
          .logWeight(
            value: _weightKg,
            unit: WeightUnit.kg,
            notes: 'Actualizado desde Mi Perfil',
          );

      if (!mounted) return;
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Perfil guardado: ${plan.goals.caloriesGoal} kcal · '
            '${plan.goals.proteinGoalG.toInt()}g proteína/día',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final syncStatus = ref.watch(cloudSyncProvider);
    final plan = _plan;
    final weightLb = (_weightKg * 2.20462).round();
    final weeklyKgAbs = plan.estimatedWeeklyChangeKg.abs();
    final weeklyLbAbs = weeklyKgAbs * 2.20462;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Cuenta y Metabolismo'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
              children: [
                // 1. Panel de Cuenta Google / Firebase
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CoachBroAvatar(
                            mood: syncStatus.isSignedIn
                                ? CoachBroMood.thumbsUp
                                : CoachBroMood.greeting,
                            size: 46,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  syncStatus.isSignedIn
                                      ? (syncStatus.user?.displayName ??
                                          'Cuenta conectada')
                                      : 'Tu Cuenta en la Nube',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  syncStatus.isSignedIn
                                      ? (syncStatus.user?.email ??
                                          'Respaldo Firebase activo')
                                      : 'Conecta Google para respaldar comidas y metas en Firebase.',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (syncStatus.isSyncing)
                        const LinearProgressIndicator(minHeight: 3)
                      else if (syncStatus.isSignedIn)
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => ref
                                    .read(cloudSyncProvider.notifier)
                                    .syncNow(),
                                icon: const Icon(Icons.sync_rounded, size: 18),
                                label: const Text('Sincronizar'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () => ref
                                  .read(cloudSyncProvider.notifier)
                                  .signOut(),
                              child: const Text('Cerrar sesión'),
                            ),
                          ],
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF1E2226),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: () => ref
                                .read(cloudSyncProvider.notifier)
                                .signInWithGoogleAndSync(),
                            icon: const Icon(Icons.login_rounded, size: 18),
                            label: const Text('Iniciar sesión con Google'),
                          ),
                        ),
                      if (syncStatus.errorMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          syncStatus.errorMessage!,
                          style: const TextStyle(
                            color: Color(0xFFC62828),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 2. Datos Personales y Biométricos
                _SectionCard(
                  title: 'Tus Datos Biométricos',
                  subtitle: 'GymBro usa esto para hablarte por tu nombre y calcular tu gasto.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: 'Tu nombre o apodo (opcional)',
                          hintText: 'Ej. Gabriel',
                          filled: true,
                          fillColor: AppColors.surfaceVariant,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (final sex in UserSex.values)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: sex == UserSex.male ? 6 : 0,
                                  left: sex == UserSex.female ? 6 : 0,
                                ),
                                child: _ChoicePill(
                                  label: sex.label,
                                  selected: _sex == sex,
                                  onTap: () => setState(() => _sex = sex),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _StepperRow(
                        label: 'Edad',
                        value: '$_age años',
                        onMinus: () =>
                            setState(() => _age = (_age - 1).clamp(14, 85)),
                        onPlus: () =>
                            setState(() => _age = (_age + 1).clamp(14, 85)),
                      ),
                      const SizedBox(height: 8),
                      _StepperRow(
                        label: 'Estatura',
                        value: '${_heightCm.toInt()} cm',
                        onMinus: () => setState(
                          () => _heightCm = (_heightCm - 1).clamp(135, 220),
                        ),
                        onPlus: () => setState(
                          () => _heightCm = (_heightCm + 1).clamp(135, 220),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _StepperRow(
                        label: 'Peso actual',
                        value: '${_weightKg.toStringAsFixed(0)} kg · $weightLb lb',
                        onMinus: () => setState(
                          () => _weightKg = (_weightKg - 1).clamp(40, 200),
                        ),
                        onPlus: () => setState(
                          () => _weightKg = (_weightKg + 1).clamp(40, 200),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 3. Metabolismo (TMB), Nivel de Actividad y Déficit
                _SectionCard(
                  title: 'Metabolismo y Actividad',
                  subtitle: 'Puedes usar Mifflin-St Jeor automático o ingresar tu TMB medida.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Ingresar TMB (metabolismo) manual',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          _useCustomBmr
                              ? 'Usando tu metabolismo basal ingresado'
                              : 'Automático (Mifflin-St Jeor: ${plan.bmr} kcal)',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        value: _useCustomBmr,
                        onChanged: (v) {
                          setState(() {
                            _useCustomBmr = v;
                            if (v && _customBmrController.text.isEmpty) {
                              _customBmrController.text = '${plan.bmr}';
                            }
                          });
                        },
                      ),
                      if (_useCustomBmr) ...[
                        TextField(
                          controller: _customBmrController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: 'Tu TMB en reposo (kcal)',
                            hintText: 'Ej. 1909',
                            filled: true,
                            fillColor: AppColors.surfaceVariant,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const Text(
                        'Nivel de actividad (Paso 2 · TDEE)',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 2.35,
                        children: [
                          for (final level in DailyActivityLevel.values)
                            InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () =>
                                  setState(() => _activityLevel = level),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _activityLevel == level
                                      ? const Color(0xFF1E2226)
                                      : AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      level.label,
                                      style: TextStyle(
                                        color: _activityLevel == level
                                            ? Colors.white
                                            : AppColors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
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
                      const SizedBox(height: 14),
                      const Text(
                        'Objetivo (Paso 3)',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final g in FitnessGoal.values)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: g == FitnessGoal.bulk ? 0 : 6,
                                ),
                                child: _ChoicePill(
                                  label: g.label,
                                  selected: _goal == g,
                                  onTap: () => setState(() => _goal = g),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (_goal != FitnessGoal.bulk) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Déficit diario (recomendado: 300–500 kcal)',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            for (final d in [300, 400, 500])
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: d == 500 ? 0 : 6,
                                  ),
                                  child: _ChoicePill(
                                    label: '-$d kcal',
                                    selected: _deficitKcal == d,
                                    onTap: () =>
                                        setState(() => _deficitKcal = d),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 4. Resultado Paso a Paso (TMB -> TDEE -> Meta + 7,700 kcal/kg)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2226),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'TU CÁLCULO NUTRICIONAL (3 PASOS)',
                        style: TextStyle(
                          color: Color(0xFFA3E635),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _CalcLine(
                        'Paso 1 · TMB (reposo)',
                        '${plan.bmr} kcal',
                      ),
                      _CalcLine(
                        'Paso 2 · Mantenimiento (TDEE)',
                        '${plan.tdee} kcal',
                      ),
                      _CalcLine(
                        'Paso 3 · Meta diaria',
                        '${plan.goals.caloriesGoal} kcal (${plan.calorieDelta >= 0 ? '+${plan.calorieDelta}' : '${plan.calorieDelta}'})',
                        highlight: true,
                      ),
                      const Divider(color: Colors.white24, height: 22),
                      Row(
                        children: [
                          _DarkMacroStat(
                            '${plan.goals.proteinGoalG.toInt()}g',
                            'Proteína',
                          ),
                          _DarkMacroStat(
                            '${plan.goals.carbsGoalG.toInt()}g',
                            'Carbs',
                          ),
                          _DarkMacroStat(
                            '${plan.goals.fatGoalG.toInt()}g',
                            'Grasas',
                          ),
                          _DarkMacroStat(
                            '~${weeklyKgAbs.toStringAsFixed(2)} kg',
                            _goal == FitnessGoal.bulk ? '+/sem' : '-/sem',
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Regla 7,700 kcal/kg: ~${weeklyKgAbs.toStringAsFixed(2)} kg (~${weeklyLbAbs.toStringAsFixed(1)} lb)/sem. '
                        'Ritmo saludable para tu peso: ${plan.healthyMinWeeklyLossKg.toStringAsFixed(2)}–${plan.healthyMaxWeeklyLossKg.toStringAsFixed(2)} kg/sem.',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 5. Botón Guardar
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1E2226),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _saving ? null : _saveProfile,
                    child: Text(
                      _saving
                          ? 'Guardando...'
                          : 'Guardar perfil y actualizar calorías',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // 6. Botón secundario: rediseñar máquinas y rutina
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: () {
                      final currentNum =
                          ref
                              .read(recommendedRoutineDayProvider)
                              .asData
                              ?.value
                              .dayNumber ??
                          1;
                      CoachBroWelcomeSheet.show(
                        context,
                        initialDayNumber: currentNum,
                        initialWeightKg: _weightKg,
                        onSyncDay: (d) => ref
                            .read(routineDaySyncControllerProvider)
                            .setTodayRoutineDay(d),
                        onCompletePlan: (result) async {
                          await ref
                              .read(routineDaySyncControllerProvider)
                              .applyOnboardingPlan(result);
                          if (mounted) _loadSavedProfile();
                        },
                      );
                    },
                    icon: const Icon(Icons.fitness_center_rounded, size: 18),
                    label: const Text(
                      'Rediseñar rutina y máquinas con GymBro',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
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
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1E2226) : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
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
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onMinus,
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
          IconButton(
            onPressed: onPlus,
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
    );
  }
}

class _CalcLine extends StatelessWidget {
  const _CalcLine(this.label, this.value, {this.highlight = false});

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: highlight ? Colors.white : Colors.white70,
              fontSize: 13,
              fontWeight: highlight ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: highlight ? const Color(0xFFA3E635) : Colors.white,
              fontSize: highlight ? 14.5 : 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkMacroStat extends StatelessWidget {
  const _DarkMacroStat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
