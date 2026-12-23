import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/coach_bro_models.dart';
import '../../../domain/models/workout_models.dart';
import '../../providers/coach_bro_providers.dart';
import '../../providers/workout_providers.dart';
import '../../widgets/coach_bro_banner.dart';
import '../../widgets/gymbro_day_sync_modal.dart';
import '../../widgets/gymbro_exercise_modal.dart';
import '../../widgets/gymbro_preworkout_modal.dart';
import '../../widgets/gymbro_routine_switcher_modal.dart';
import 'active_workout_screen.dart';

/// Pantalla de Rutina ("Plan Diario") inspirada en el timeline minimalista
/// de la referencia de Pinterest: franja semanal superior + timeline de días.
class RoutineOverviewScreen extends ConsumerWidget {
  const RoutineOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTemplateAsync = ref.watch(activeRoutineTemplateProvider);
    final daysAsync = ref.watch(routineDaysProvider);
    final recommendedAsync = ref.watch(recommendedRoutineDayProvider);
    final activeState = ref.watch(activeWorkoutProvider);
    final coachInteraction = ref.watch(coachBroInteractionProvider);

    final activeTemplate = activeTemplateAsync.asData?.value;
    final coachMessage = CoachBroDialogueEngine.forRoutineOverview(
      recommendedDay: recommendedAsync.asData?.value,
      hasActiveSession: activeState.hasActiveSession,
      tapCycle: coachInteraction.routineTapCount,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(activeTemplate?.name ?? 'Tu Rutina'),
        actions: [
          if (daysAsync.asData?.value != null) ...[
            IconButton(
              tooltip: 'Cambiar o analizar rutina',
              onPressed: () {
                final days = daysAsync.asData!.value;
                GymBroRoutineSwitcherModal.show(
                  context,
                  activeTemplateId: activeTemplate?.id ?? 'recomp_5d',
                  currentDays: days,
                  onSelectTemplate: (template) {
                    ref
                        .read(routineDaySyncControllerProvider)
                        .switchRoutineTemplate(template);
                  },
                );
              },
              icon: const Icon(Icons.tune_rounded),
            ),
            TextButton.icon(
              onPressed: () {
                final days = daysAsync.asData!.value;
                final currentNum = recommendedAsync.asData?.value.dayNumber ?? 1;
                GymBroDaySyncModal.show(
                  context,
                  days: days,
                  currentDayNumber: currentNum,
                  onSelectDay: (dayNumber) {
                    ref
                        .read(routineDaySyncControllerProvider)
                        .setTodayRoutineDay(dayNumber);
                  },
                );
              },
              icon: const Icon(Icons.sync_rounded, size: 17),
              label: Text(
                'Día ${recommendedAsync.asData?.value.dayNumber ?? 1}',
              ),
            ),
          ],
          if (activeState.hasActiveSession)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.ink,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                ),
                onPressed: () => _openActiveWorkout(context),
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Reanudar'),
              ),
            ),
        ],
      ),
      body: daysAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error al cargar rutina: $err')),
        data: (days) {
          final recommendedId = recommendedAsync.asData?.value.id;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
            children: [
              // Franja semanal minimalista (estilo Pinterest "Daily Plan")
              const _WeeklyCalendarStrip(),
              const SizedBox(height: 16),

              // GymBro interactivo
              CoachBroBanner(
                coachMessage: coachMessage,
                compact: true,
                onPoke: () => ref
                    .read(coachBroInteractionProvider.notifier)
                    .pokeRoutine(),
              ),
              const SizedBox(height: 18),

              // Timeline vertical con los 5 días
              for (var i = 0; i < days.length; i++)
                _TimelineRoutineItem(
                  day: days[i],
                  isRecommended: days[i].id == recommendedId,
                  isRunning: activeState.routineDay?.id == days[i].id &&
                      activeState.hasActiveSession,
                  isLast: i == days.length - 1,
                  onStart: () async {
                    final alreadyRunning =
                        activeState.routineDay?.id == days[i].id &&
                        activeState.hasActiveSession;
                    if (!alreadyRunning) {
                      final confirmed = await GymBroPreWorkoutModal.show(
                        context,
                        days[i],
                      );
                      if (!confirmed || !context.mounted) return;
                    }
                    await ref
                        .read(activeWorkoutProvider.notifier)
                        .startOrResumeDay(days[i]);
                    if (context.mounted) {
                      _openActiveWorkout(context);
                    }
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  void _openActiveWorkout(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ActiveWorkoutScreen()),
    );
  }
}

class _WeeklyCalendarStrip extends StatelessWidget {
  const _WeeklyCalendarStrip();

  static const _dayLetters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < 7; i++)
            Builder(
              builder: (_) {
                final date = monday.add(Duration(days: i));
                final isToday = date.day == now.day &&
                    date.month == now.month &&
                    date.year == now.year;
                return Container(
                  width: 40,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isToday ? AppColors.ink : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _dayLetters[i],
                        style: TextStyle(
                          color: isToday
                              ? Colors.white.withValues(alpha: 0.72)
                              : AppColors.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          color:
                              isToday ? Colors.white : AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _TimelineRoutineItem extends StatelessWidget {
  const _TimelineRoutineItem({
    required this.day,
    required this.isRecommended,
    required this.isRunning,
    required this.isLast,
    required this.onStart,
  });

  final RoutineDay day;
  final bool isRecommended;
  final bool isRunning;
  final bool isLast;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final totalSets = day.exercises.fold<int>(0, (s, e) => s + e.targetSets);
    final highlighted = isRunning || isRecommended;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Columna izquierda de timeline
          SizedBox(
            width: 34,
            child: Column(
              children: [
                const SizedBox(height: 14),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: highlighted ? AppColors.ink : AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: highlighted ? AppColors.ink : AppColors.border,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${day.dayNumber}',
                      style: TextStyle(
                        color: highlighted
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Tarjeta derecha del día
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: highlighted ? AppColors.ink : AppColors.border,
                    width: highlighted ? 1.4 : 1,
                  ),
                ),
                child: ExpansionTile(
                  initiallyExpanded: highlighted,
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          day.title,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      if (isRunning)
                        const _StatusPill(label: 'EN CURSO', solid: true)
                      else if (isRecommended)
                        const _StatusPill(label: 'HOY', solid: true),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${day.exercises.length} bloques · $totalSets series${day.cardioFinisher != null ? ' · + Cardio' : ''}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  children: [
                    for (final ex in day.exercises) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => GymBroExerciseModal.show(
                                context,
                                exercise: ex,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.border,
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(7),
                                        child: Image.asset(
                                          CoachBroExerciseArt.assetForExercise(
                                            ex.name,
                                          ),
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, _, _) => const Icon(
                                            Icons.fitness_center_rounded,
                                            color: AppColors.ink,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            ex.name,
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                          Text(
                                            '${ex.targetSets} × ${ex.targetReps}  •  Descanso ${ex.restSeconds}s',
                                            style: const TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (ex.variants.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Padding(
                                padding: const EdgeInsets.only(left: 52),
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final variant in ex.variants)
                                      InkWell(
                                        borderRadius: BorderRadius.circular(10),
                                        onTap: () => GymBroExerciseModal.show(
                                          context,
                                          exercise: ex,
                                          selectedVariant: variant,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.fromLTRB(
                                            4,
                                            4,
                                            8,
                                            4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceVariant,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: AppColors.border,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 24,
                                                height: 24,
                                                padding:
                                                    const EdgeInsets.all(2),
                                                decoration: BoxDecoration(
                                                  color: AppColors.surface,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Image.asset(
                                                  CoachBroExerciseArt
                                                      .assetForExercise(
                                                    variant.name,
                                                  ),
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (_, _, _) =>
                                                      const Icon(
                                                    Icons
                                                        .swap_horiz_rounded,
                                                    size: 14,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Flexible(
                                                child: Text(
                                                  variant.name,
                                                  style: const TextStyle(
                                                    color:
                                                        AppColors.textSecondary,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (day.cardioFinisher != null) ...[
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.local_fire_department_rounded,
                              color: AppColors.ink,
                              size: 17,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Finisher Cardio: ${day.cardioFinisher}',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: onStart,
                        icon: Icon(
                          isRunning
                              ? Icons.play_arrow_rounded
                              : Icons.fitness_center_rounded,
                          size: 18,
                        ),
                        label: Text(
                          isRunning
                              ? 'Continuar Entrenamiento'
                              : 'Iniciar ${day.title}',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, this.solid = false});

  final String label;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: solid ? AppColors.ink : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: solid ? Colors.white : AppColors.textPrimary,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
