import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../domain/models/coach_bro_models.dart';
import '../../providers/coach_bro_providers.dart';
import '../../providers/nutrition_providers.dart';
import '../../providers/progress_providers.dart';
import '../../providers/workout_providers.dart';
import '../../widgets/coach_bro_banner.dart';
import '../../widgets/coach_bro_welcome_sheet.dart';
import '../../widgets/macro_progress_ring.dart';
import '../../widgets/section_header.dart';
import '../nutrition/meal_scan_sheet.dart';
import '../workout/active_workout_screen.dart';

/// Pantalla de inicio ("Hoy"): Coach Bro interactivo, entrenamiento recomendado,
/// anillo de proteína y calorías, registro rápido de peso corporal y pasos diarios.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateToTab,
  });

  final ValueChanged<int> onNavigateToTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recommendedAsync = ref.watch(recommendedRoutineDayProvider);
    final activeState = ref.watch(activeWorkoutProvider);
    final nutritionAsync = ref.watch(dailyNutritionProvider);
    final weightAsync = ref.watch(latestBodyWeightProvider);
    final weightUnit = ref.watch(weightDisplayUnitProvider);
    final stepsAsync = ref.watch(todayStepsProvider);
    final coachInteraction = ref.watch(coachBroInteractionProvider);

    final coachMessage = CoachBroDialogueEngine.forDashboard(
      recommendedDay: recommendedAsync.asData?.value,
      hasActiveWorkout: activeState.hasActiveSession,
      activeCompletedSets: activeState.completedSetsCount,
      activeTotalSets: activeState.totalSetsCount,
      nutrition: nutritionAsync.asData?.value,
      steps: stepsAsync.asData?.value,
      tapCycle: coachInteraction.dashboardTapCount,
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('GymRat Tracker'),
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
        actions: [
          IconButton(
            tooltip: 'Recorrido con Coach Bro',
            onPressed: () {
              showModalBottomSheet<void>(
                context: context,
                backgroundColor: AppColors.surface,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (_) => const CoachBroWelcomeSheet(),
              );
            },
            icon: const CoachBroAvatar(
              mood: CoachBroMood.greeting,
              size: 34,
              animate: false,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: const Icon(
                Icons.offline_bolt_rounded,
                size: 16,
                color: AppColors.neonGreen,
              ),
              label: const Text(
                'Offline',
                style: TextStyle(fontSize: 11, color: AppColors.neonGreen),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(recommendedRoutineDayProvider);
          ref.invalidate(dailyNutritionProvider);
          ref.invalidate(latestBodyWeightProvider);
          ref.invalidate(todayStepsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            // 0. Coach Bro interactivo estilo Duolingo
            CoachBroBanner(
              coachMessage: coachMessage,
              onPoke: () =>
                  ref.read(coachBroInteractionProvider.notifier).pokeDashboard(),
            ),
            const SizedBox(height: 16),

            // 1. Tarjeta de Entrenamiento de Hoy
            recommendedAsync.when(
              loading: () => const _LoadingCard(),
              error: (e, _) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Error cargando rutina: $e'),
                ),
              ),
              data: (day) {
                final isResuming = activeState.hasActiveSession;
                final displayTitle = isResuming
                    ? activeState.routineDay!.title
                    : day.title;
                final displayFocus = isResuming
                    ? '${activeState.completedSetsCount}/${activeState.totalSetsCount} series completadas'
                    : day.focus;

                return Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.surfaceHighlight,
                        AppColors.surface,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isResuming
                          ? AppColors.athleticAmber
                          : AppColors.neonGreen.withValues(alpha: 0.7),
                      width: 1.4,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: (isResuming
                                      ? AppColors.athleticAmber
                                      : AppColors.neonGreen)
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isResuming
                                  ? 'ENTRENAMIENTO EN CURSO'
                                  : 'ENTRENO DE HOY',
                              style: TextStyle(
                                color: isResuming
                                    ? AppColors.athleticAmber
                                    : AppColors.neonGreen,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => onNavigateToTab(1),
                            child: const Text('Ver plan'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        displayTitle,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        displayFocus,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      if (day.cardioFinisher != null && !isResuming) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(
                              Icons.local_fire_department_rounded,
                              size: 16,
                              color: AppColors.athleticAmber,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                day.cardioFinisher!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.athleticAmber,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            if (!isResuming) {
                              await ref
                                  .read(activeWorkoutProvider.notifier)
                                  .startOrResumeDay(day);
                            }
                            if (context.mounted) {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const ActiveWorkoutScreen(),
                                ),
                              );
                            }
                          },
                          icon: Icon(
                            isResuming
                                ? Icons.play_arrow_rounded
                                : Icons.fitness_center_rounded,
                          ),
                          label: Text(
                            isResuming ? 'Reanudar Entreno' : 'Iniciar Entreno',
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 18),

            // 2. Anillo de Proteína del Día y Calorías
            const SectionHeader(
              title: 'Proteína y Calorías Hoy',
              subtitle: 'Recomposición corporal · Meta 180g proteína',
            ),
            const SizedBox(height: 10),
            nutritionAsync.when(
              loading: () => const _LoadingCard(),
              error: (e, _) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Error: $e'),
                ),
              ),
              data: (summary) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            MacroProgressRing(
                              consumedProteinG: summary.totalProteinG,
                              goalProteinG: summary.goals.proteinGoalG,
                              size: 106,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${summary.totalCalories} / ${summary.goals.caloriesGoal} kcal',
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Carbs: ${summary.totalCarbsG.toStringAsFixed(0)}g / ${summary.goals.carbsGoalG.toStringAsFixed(0)}g',
                                    style: const TextStyle(
                                      color: AppColors.electricCyan,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Grasas: ${summary.totalFatG.toStringAsFixed(0)}g / ${summary.goals.fatGoalG.toStringAsFixed(0)}g',
                                    style: const TextStyle(
                                      color: AppColors.athleticAmber,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  FilledButton.tonalIcon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.neonGreen
                                          .withValues(alpha: 0.16),
                                      foregroundColor: AppColors.neonGreen,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const MealScanScreen(),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Escanear Comida'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 18),

            // 3. Peso Corporal + Pasos Diarios
            SectionHeader(
              title: 'Seguimiento Diario',
              trailing: TextButton(
                onPressed: () => onNavigateToTab(3),
                child: const Text('Gráficas y PRs'),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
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
                              Row(
                                children: [
                                  const Icon(
                                    Icons.monitor_weight_outlined,
                                    color: AppColors.electricCyan,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'Peso',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${displayVal.toStringAsFixed(1)} ${weightUnit.label}',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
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
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: () =>
                                      _showQuickWeightDialog(context, ref, kg),
                                  child: const Text('Registrar peso'),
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
                      padding: const EdgeInsets.all(14),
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
                                    color: AppColors.athleticAmber,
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
                              const SizedBox(height: 8),
                              Text(
                                '${entry.steps}',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: entry.progress.clamp(0.0, 1.0),
                                  minHeight: 5,
                                  backgroundColor: AppColors.surfaceVariant,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        AppColors.athleticAmber,
                                      ),
                                ),
                              ),
                              const SizedBox(height: 8),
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
                ref.read(weightDisplayUnitProvider.notifier).setUnit(selectedUnit);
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

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
