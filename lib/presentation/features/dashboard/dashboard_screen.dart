import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../domain/models/coach_bro_models.dart';
import '../../../domain/models/nutrition_models.dart';
import '../../../domain/models/progress_models.dart';
import '../../../domain/models/workout_models.dart';
import '../../providers/coach_bro_providers.dart';
import '../../providers/database_provider.dart';
import '../../providers/nutrition_providers.dart';
import '../../providers/progress_providers.dart';
import '../../providers/workout_providers.dart';
import '../../widgets/coach_bro_banner.dart';
import '../../widgets/gymbro_day_sync_modal.dart';
import '../../widgets/gymbro_preworkout_modal.dart';
import '../../widgets/gymbro_routine_switcher_modal.dart';
import '../../widgets/gymbro_story_cutscene.dart';
import '../../widgets/section_header.dart';
import '../nutrition/meal_scan_sheet.dart';
import '../profile/profile_account_screen.dart';
import '../workout/active_workout_screen.dart';

/// Pantalla de inicio ("Hoy") inspirada en estética minimalista blanco y negro:
/// Header limpio con GymBro, Tarjeta Hero negra ("Actividad de Hoy"),
/// globo interactivo de GymBro, selector horizontal de días y métricas diarias.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateToTab,
  });

  final ValueChanged<int> onNavigateToTab;

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int? _selectedPreviewDayId;

  @override
  Widget build(BuildContext context) {
    final daysAsync = ref.watch(routineDaysProvider);
    final recommendedAsync = ref.watch(recommendedRoutineDayProvider);
    final activeState = ref.watch(activeWorkoutProvider);
    final nutritionAsync = ref.watch(dailyNutritionProvider);
    final weightAsync = ref.watch(latestBodyWeightProvider);
    final weightUnit = ref.watch(weightDisplayUnitProvider);
    final stepsAsync = ref.watch(todayStepsProvider);
    final coachInteraction = ref.watch(coachBroInteractionProvider);

    final recommendedDay = recommendedAsync.asData?.value;
    final nutrition = nutritionAsync.asData?.value;
    final steps = stepsAsync.asData?.value;

    final coachMessage = CoachBroDialogueEngine.forDashboard(
      recommendedDay: recommendedDay,
      hasActiveWorkout: activeState.hasActiveSession,
      activeCompletedSets: activeState.completedSetsCount,
      activeTotalSets: activeState.totalSetsCount,
      nutrition: nutrition,
      steps: steps,
      tapCycle: coachInteraction.dashboardTapCount,
    );

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 16,
        title: Row(
          children: [
            CoachBroAvatar(
              mood: CoachBroMood.greeting,
              size: 42,
              accentColor: AppColors.neonGreen,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileAccountScreen(),
                  ),
                );
              },
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'GymRat Tracker',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  AppDateUtils.formatFriendlyDate(DateTime.now()),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MealScanScreen(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.ink,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.ink,
        onRefresh: () async {
          ref.invalidate(routineDaysProvider);
          ref.invalidate(recommendedRoutineDayProvider);
          ref.invalidate(dailyNutritionProvider);
          ref.invalidate(latestBodyWeightProvider);
          ref.invalidate(todayStepsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
          children: [
            // 1. Tarjeta Hero Negra ("Actividad de Hoy") estilo Pinterest B&W
            _TodayHeroBlackCard(
              recommendedDay: recommendedDay,
              activeState: activeState,
              nutrition: nutrition,
              steps: steps,
              onSyncDay: daysAsync.asData?.value == null
                  ? null
                  : () {
                      final days = daysAsync.asData!.value;
                      GymBroDaySyncModal.show(
                        context,
                        days: days,
                        currentDayNumber: recommendedDay?.dayNumber ?? 1,
                        onSelectDay: (dayNumber) {
                          setState(() => _selectedPreviewDayId = null);
                          ref
                              .read(routineDaySyncControllerProvider)
                              .setTodayRoutineDay(dayNumber);
                        },
                      );
                    },
              onStartOrResume: () async {
                final targetDay = activeState.hasActiveSession
                    ? activeState.routineDay!
                    : recommendedDay;
                if (targetDay == null) return;
                if (!activeState.hasActiveSession) {
                  final confirmed = await GymBroPreWorkoutModal.show(
                    context,
                    targetDay,
                  );
                  if (!confirmed || !context.mounted) return;
                  await ref
                      .read(activeWorkoutProvider.notifier)
                      .startOrResumeDay(targetDay);
                }
                if (context.mounted) {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ActiveWorkoutScreen(),
                    ),
                  );
                }
              },
            ),

            const SizedBox(height: 16),

            // 2. GymBro interactivo estilo Duolingo
            CoachBroBanner(
              coachMessage: coachMessage,
              onPoke: () => _openCheckInModal(
                context,
                recommendedDay: recommendedDay,
                remainingProteinG: nutrition?.remainingProteinG ?? 180,
              ),
              actionLabel: 'Hablar con GymBro',
              onAction: () => _openCheckInModal(
                context,
                recommendedDay: recommendedDay,
                remainingProteinG: nutrition?.remainingProteinG ?? 180,
              ),
            ),

            const SizedBox(height: 20),

            // 3. Selector horizontal de días + botón Cambiar / Analizar rutina
            SectionHeader(
              title: ref.watch(activeRoutineTemplateProvider).asData?.value.name ??
                  'Tu Rutina',
              trailing: TextButton(
                onPressed: () {
                  final days = daysAsync.asData?.value;
                  if (days == null) {
                    widget.onNavigateToTab(1);
                    return;
                  }
                  final activeId =
                      ref.read(activeRoutineTemplateProvider).asData?.value.id ??
                      'recomp_5d';
                  GymBroRoutineSwitcherModal.show(
                    context,
                    activeTemplateId: activeId,
                    currentDays: days,
                    onSelectTemplate: (template) {
                      setState(() => _selectedPreviewDayId = null);
                      ref
                          .read(routineDaySyncControllerProvider)
                          .switchRoutineTemplate(template);
                    },
                  );
                },
                child: const Text('Cambiar / Analizar'),
              ),
            ),
            const SizedBox(height: 10),
            daysAsync.when(
              loading: () => const _LoadingCard(),
              error: (e, _) => Text('Error: $e'),
              data: (days) {
                if (days.isEmpty) return const SizedBox.shrink();
                final activeId =
                    _selectedPreviewDayId ?? recommendedDay?.id ?? days.first.id;
                final previewDay = days.firstWhere(
                  (d) => d.id == activeId,
                  orElse: () => days.first,
                );

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: days.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final day = days[index];
                          final selected = day.id == previewDay.id;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _selectedPreviewDayId = day.id),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.ink
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.ink
                                      : AppColors.border,
                                ),
                              ),
                              child: Text(
                                'Día ${day.dayNumber}',
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    _RoutinePreviewCard(
                      day: previewDay,
                      isRecommended: previewDay.id == recommendedDay?.id,
                      onStart: () async {
                        final alreadyRunning =
                            activeState.routineDay?.id == previewDay.id &&
                            activeState.hasActiveSession;
                        if (!alreadyRunning) {
                          final confirmed = await GymBroPreWorkoutModal.show(
                            context,
                            previewDay,
                          );
                          if (!confirmed || !context.mounted) return;
                        }
                        await ref
                            .read(activeWorkoutProvider.notifier)
                            .startOrResumeDay(previewDay);
                        if (context.mounted) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ActiveWorkoutScreen(),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 22),

            // 4. Seguimiento Diario (Peso Corporal y Pasos)
            SectionHeader(
              title: 'Seguimiento Diario',
              trailing: TextButton(
                onPressed: () => widget.onNavigateToTab(3),
                child: const Text('Gráficas y PRs'),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: weightAsync.when(
                        loading: () => const SizedBox(
                          height: 92,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (e, _) => Text('$e'),
                        data: (entry) {
                          final kg = entry?.weightKg ?? 94.2;
                          final displayVal = UnitConverter.convert(
                            kg,
                            WeightUnit.kg,
                            weightUnit,
                          );
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.monitor_weight_outlined,
                                    color: AppColors.ink,
                                    size: 18,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Peso',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '${displayVal.toStringAsFixed(1)} ${weightUnit.label}',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${UnitConverter.kgToLb(kg).toStringAsFixed(1)} lb · ${kg.toStringAsFixed(1)} kg',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: () =>
                                      _showQuickWeightDialog(context, ref, kg),
                                  child: const Text('Registrar'),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: stepsAsync.when(
                        loading: () => const SizedBox(
                          height: 92,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (e, _) => Text('$e'),
                        data: (entry) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.directions_walk_rounded,
                                    color: AppColors.ink,
                                    size: 18,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Pasos Hoy',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '${entry.steps}',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: entry.progress.clamp(0.0, 1.0),
                                  minHeight: 5,
                                  backgroundColor: AppColors.surfaceVariant,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        AppColors.ink,
                                      ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                      ),
                                      onPressed: () => ref
                                          .read(progressControllerProvider)
                                          .addTodaySteps(1000),
                                      child: const Text('+1k'),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                      ),
                                      onPressed: () => _showQuickStepsDialog(
                                        context,
                                        ref,
                                        entry.steps,
                                      ),
                                      child: const Text('Editar'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCheckInModal(
    BuildContext context, {
    required RoutineDay? recommendedDay,
    required double remainingProteinG,
  }) async {
    final db = ref.read(appDatabaseProvider);
    final savedName = (await db.getSetting('user_name'))?.trim();
    final heroName = (savedName != null && savedName.isNotEmpty)
        ? savedName
        : 'crack';
    final nutrition = ref.read(dailyNutritionProvider).asData?.value;
    final dayTitle = recommendedDay?.title ?? 'tu rutina de hoy';
    final calGoal = nutrition?.goals.caloriesGoal ?? 2350;
    final calNow = nutrition?.totalCalories ?? 0;

    if (!mounted) return;
    await GymBroStoryCutscene.show(
      this.context,
      lines: [
        GymBroStoryLine(
          mood: CoachBroMood.greeting,
          missionBadge: 'MISIÓN DE HOY',
          text:
              '¡Qué onda, $heroName! Hoy toca atacar $dayTitle. Cada serie suma para tu recomposición corporal.',
        ),
        GymBroStoryLine(
          mood: remainingProteinG <= 0
              ? CoachBroMood.celebrate
              : CoachBroMood.nutrition,
          missionBadge: 'ESTADO NUTRICIONAL',
          text: remainingProteinG <= 0
              ? '¡Brutal! Ya cerraste tu meta de proteína de hoy ($calNow / $calGoal kcal). ¡Ahora a romper marcas!'
              : 'Llevas $calNow de $calGoal kcal y te faltan ${remainingProteinG.toStringAsFixed(0)}g de proteína. ¿Listo para cumplir la misión?',
          primaryActionLabel: '¡A entrenar!',
          onPrimaryAction: () async {
            final active = ref.read(activeWorkoutProvider);
            final targetDay = active.hasActiveSession
                ? active.routineDay
                : recommendedDay;
            if (targetDay == null) return;
            if (!active.hasActiveSession) {
              await ref
                  .read(activeWorkoutProvider.notifier)
                  .startOrResumeDay(targetDay);
            }
            if (!mounted) return;
            await Navigator.of(this.context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ActiveWorkoutScreen(),
              ),
            );
          },
          secondaryActionLabel: 'Mi Perfil',
          onSecondaryAction: () {
            if (!mounted) return;
            Navigator.of(this.context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ProfileAccountScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _showQuickWeightDialog(
    BuildContext context,
    WidgetRef ref,
    double currentKg,
  ) async {
    var selectedUnit = ref.read(weightDisplayUnitProvider);
    final initialVal = UnitConverter.convert(
      currentKg,
      WeightUnit.kg,
      selectedUnit,
    );
    final ctrl = TextEditingController(text: initialVal.toStringAsFixed(1));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Registrar peso corporal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<WeightUnit>(
                segments: const [
                  ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
                  ButtonSegment(value: WeightUnit.lb, label: Text('lb')),
                ],
                selected: {selectedUnit},
                onSelectionChanged: (sel) {
                  final next = sel.first;
                  final current =
                      double.tryParse(ctrl.text.replaceAll(',', '.')) ??
                      initialVal;
                  final converted = UnitConverter.convert(
                    current,
                    selectedUnit,
                    next,
                  );
                  setModalState(() {
                    selectedUnit = next;
                    ctrl.text = converted.toStringAsFixed(1);
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Peso (${selectedUnit.label})',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                final val = double.tryParse(ctrl.text.replaceAll(',', '.'));
                if (val == null || val <= 0) return;
                ref
                    .read(weightDisplayUnitProvider.notifier)
                    .setUnit(selectedUnit);
                await ref
                    .read(progressControllerProvider)
                    .logWeight(value: val, unit: selectedUnit);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showQuickStepsDialog(
    BuildContext context,
    WidgetRef ref,
    int currentSteps,
  ) async {
    final ctrl = TextEditingController(text: currentSteps.toString());
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Pasos diarios'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Pasos acumulados hoy',
            helperText: 'Meta diaria: 10,000 pasos',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              final steps = int.tryParse(ctrl.text);
              if (steps == null) return;
              await ref.read(progressControllerProvider).setTodaySteps(steps);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Actualizar'),
          ),
        ],
      ),
    );
  }
}

class _TodayHeroBlackCard extends StatelessWidget {
  const _TodayHeroBlackCard({
    required this.recommendedDay,
    required this.activeState,
    required this.nutrition,
    required this.steps,
    required this.onStartOrResume,
    this.onSyncDay,
  });

  final RoutineDay? recommendedDay;
  final ActiveWorkoutState activeState;
  final DailyNutritionSummary? nutrition;
  final DailyStepsEntry? steps;
  final VoidCallback onStartOrResume;
  final VoidCallback? onSyncDay;

  @override
  Widget build(BuildContext context) {
    final isResuming = activeState.hasActiveSession;
    final dayTitle = isResuming
        ? activeState.routineDay!.title
        : (recommendedDay?.title ?? 'Cargando rutina...');

    final consumedProt = nutrition?.totalProteinG ?? 0;
    final goalProt = nutrition?.goals.proteinGoalG ?? 180;
    final protRatio = goalProt <= 0
        ? 0.0
        : (consumedProt / goalProt).clamp(0.0, 1.0);

    final calories = nutrition?.totalCalories ?? 0;
    final calGoal = nutrition?.goals.caloriesGoal ?? 2350;
    final calRatio = calGoal <= 0 ? 0.0 : (calories / calGoal).clamp(0.0, 1.0);

    final stepsCount = steps?.steps ?? 0;
    final stepsGoal = steps?.goal ?? 10000;
    final stepsRatio = stepsGoal <= 0
        ? 0.0
        : (stepsCount / stepsGoal).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceHighlight,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isResuming ? 'Entreno en curso' : 'Actividad de Hoy',
                          style: const TextStyle(
                            color: AppColors.onDarkSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (!isResuming && onSyncDay != null) ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: onSyncDay,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.sync_rounded,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Cambiar día',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      dayTitle,
                      style: const TextStyle(
                        color: AppColors.onDarkPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _DarkCardRing(
                progress: protRatio,
                topText: '${consumedProt.toStringAsFixed(0)}g',
                bottomText: 'de ${goalProt.toStringAsFixed(0)}g',
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _HeroMetric(
                  value: '$calories kcal',
                  label: 'Calorías',
                  progress: calRatio,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _HeroMetric(
                  value: '${consumedProt.toStringAsFixed(0)} g',
                  label: 'Proteína',
                  progress: protRatio,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _HeroMetric(
                  value: '$stepsCount',
                  label: 'Pasos',
                  progress: stepsRatio,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.ink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: onStartOrResume,
              icon: Icon(
                isResuming
                    ? Icons.play_arrow_rounded
                    : Icons.fitness_center_rounded,
                size: 19,
              ),
              label: Text(
                isResuming ? 'Reanudar Entreno' : 'Iniciar Entreno',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkCardRing extends StatelessWidget {
  const _DarkCardRing({
    required this.progress,
    required this.topText,
    required this.bottomText,
  });

  final double progress;
  final String topText;
  final String bottomText;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 74,
      height: 74,
      child: CustomPaint(
        painter: _HeroRingPainter(progress: progress),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                topText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                bottomText,
                style: const TextStyle(
                  color: AppColors.onDarkSecondary,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroRingPainter extends CustomPainter {
  _HeroRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - 6) / 2;

    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;

    final progressPaint = Paint()
      ..color = AppColors.neonGreenBright
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _HeroRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.value,
    required this.label,
    required this.progress,
  });

  final String value;
  final String label;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onDarkSecondary,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progress.clamp(0.05, 1.0),
            minHeight: 3.5,
            backgroundColor: Colors.white.withValues(alpha: 0.16),
            valueColor: const AlwaysStoppedAnimation<Color>(
              AppColors.neonGreenBright,
            ),
          ),
        ),
      ],
    );
  }
}

class _RoutinePreviewCard extends StatelessWidget {
  const _RoutinePreviewCard({
    required this.day,
    required this.isRecommended,
    required this.onStart,
  });

  final RoutineDay day;
  final bool isRecommended;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final totalSets = day.exercises.fold<int>(0, (s, e) => s + e.targetSets);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isRecommended)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'RECOMENDADO HOY',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      Text(
                        day.title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        day.focus,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  onPressed: onStart,
                  child: const Text('Entrenar'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${day.exercises.length} ejercicios',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '$totalSets series objetivo',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  day.cardioFinisher != null ? '+ Cardio' : 'Solo pesas',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: SizedBox(
        height: 110,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
