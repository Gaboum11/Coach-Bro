import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../domain/models/coach_bro_models.dart';
import '../../providers/coach_bro_providers.dart';
import '../../providers/workout_providers.dart';
import '../../widgets/coach_bro_banner.dart';
import '../../widgets/coach_bro_celebration_dialog.dart';
import '../../widgets/floating_rest_timer.dart';
import 'widgets/exercise_logger_card.dart';

class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  ConsumerState<ActiveWorkoutScreen> createState() =>
      _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  final TextEditingController _sessionNotesController = TextEditingController();
  bool _syncedInitialNote = false;

  @override
  void dispose() {
    _sessionNotesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(activeWorkoutProvider);
    final notifier = ref.read(activeWorkoutProvider.notifier);
    final coachInteraction = ref.watch(coachBroInteractionProvider);

    if (state.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final day = state.routineDay;
    if (day == null || !state.hasActiveSession) {
      return Scaffold(
        appBar: AppBar(title: const Text('Entrenamiento')),
        body: const Center(
          child: Text('Selecciona un día de rutina para iniciar.'),
        ),
      );
    }

    if (!_syncedInitialNote) {
      _sessionNotesController.text = state.sessionNotes;
      _syncedInitialNote = true;
    }

    final progress = state.totalSetsCount == 0
        ? 0.0
        : state.completedSetsCount / state.totalSetsCount;

    final coachMessage = CoachBroDialogueEngine.forActiveWorkout(
      day: day,
      completedSets: state.completedSetsCount,
      totalSets: state.totalSetsCount,
      cardioCompleted: state.cardioCompleted,
      lastSwitchedVariantName: coachInteraction.lastSwitchedVariantName,
      tapCycle: coachInteraction.workoutTapCount,
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(day.title, style: const TextStyle(fontSize: 16)),
            Text(
              '${state.completedSetsCount}/${state.totalSetsCount} series completadas',
              style: const TextStyle(
                color: AppColors.neonGreen,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          // Selector rápido kg / lb
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: SegmentedButton<WeightUnit>(
              showSelectedIcon: false,
              style: ButtonStyle(
                visualDensity: VisualDensity.compact,
                padding: WidgetStateProperty.all(
                  const EdgeInsets.symmetric(horizontal: 8),
                ),
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  return states.contains(WidgetState.selected)
                      ? AppColors.neonGreen
                      : AppColors.surfaceVariant;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  return states.contains(WidgetState.selected)
                      ? const Color(0xFF0A0D00)
                      : AppColors.textSecondary;
                }),
              ),
              segments: const [
                ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
                ButtonSegment(value: WeightUnit.lb, label: Text('lb')),
              ],
              selected: {state.unit},
              onSelectionChanged: (sel) => notifier.toggleUnit(sel.first),
            ),
          ),
          IconButton(
            tooltip: 'Temporizador de descanso',
            icon: const Icon(Icons.timer_outlined, color: AppColors.neonGreen),
            onPressed: () {
              ref.read(restTimerProvider.notifier).start(
                    exerciseLabel: day.title,
                  );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            backgroundColor: AppColors.surfaceVariant,
            valueColor: const AlwaysStoppedAnimation<Color>(
              AppColors.neonGreen,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
              children: [
                CoachBroBanner(
                  coachMessage: coachMessage,
                  compact: true,
                  onPoke: () => ref
                      .read(coachBroInteractionProvider.notifier)
                      .pokeWorkout(),
                ),
                const SizedBox(height: 14),
                for (final exercise in day.exercises) ...[
                  ExerciseLoggerCard(
                    exercise: exercise,
                    selectedVariant: state.selectedVariants[exercise.id],
                    unit: state.unit,
                    sets: state.setsByExercise[exercise.id] ?? const [],
                    history: state.historyByExercise[exercise.id],
                    exerciseNote: state.notesByExercise[exercise.id] ?? '',
                    onVariantChanged: (variant) {
                      notifier.selectVariant(exercise, variant);
                      ref
                          .read(coachBroInteractionProvider.notifier)
                          .announceVariantSwitch(variant?.name);
                    },
                    onSetUpdated: ({
                      required setNumber,
                      weight,
                      reps,
                      completed,
                    }) => notifier.updateSet(
                      exercise: exercise,
                      setNumber: setNumber,
                      weight: weight,
                      reps: reps,
                      completed: completed,
                    ),
                    onAddSet: () => notifier.addExtraSet(exercise),
                    onNoteChanged: (note) =>
                        notifier.updateExerciseNotes(exercise, note),
                  ),
                  const SizedBox(height: 14),
                ],

                // Finisher de Cardio si aplica para el día
                if (day.cardioFinisher != null) ...[
                  Card(
                    child: CheckboxListTile(
                      value: state.cardioCompleted,
                      activeColor: AppColors.athleticAmber,
                      checkColor: const Color(0xFF1A1000),
                      title: const Text(
                        'Finisher Cardio',
                        style: TextStyle(
                          color: AppColors.athleticAmber,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        day.cardioFinisher!,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                      secondary: const Icon(
                        Icons.local_fire_department_rounded,
                        color: AppColors.athleticAmber,
                      ),
                      onChanged: (val) =>
                          notifier.toggleCardioCompleted(val ?? false),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Notas generales de la sesión
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Notas de la sesión',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _sessionNotesController,
                          maxLines: 2,
                          onChanged: notifier.updateSessionNotes,
                          decoration: const InputDecoration(
                            hintText:
                                'Ej: Energía alta, buena congestión en pecho, subir 2.5 kg próxima semana...',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _confirmFinishWorkout(context),
                    icon: const Icon(Icons.flag_rounded),
                    label: const Text('Finalizar y Guardar Entrenamiento'),
                  ),
                ),
              ],
            ),
          ),
          const FloatingRestTimer(),
        ],
      ),
    );
  }

  Future<void> _confirmFinishWorkout(BuildContext context) async {
    final state = ref.read(activeWorkoutProvider);
    final routineTitle = state.routineDay?.title ?? 'tu sesión';
    final completedSets = state.completedSetsCount;
    final totalSets = state.totalSetsCount;
    final cardioDone = state.cardioCompleted;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('¿Finalizar sesión?'),
        content: Text(
          'Registraste $completedSets de $totalSets series. Todo queda guardado offline en SQLite para tu referencia histórica y PRs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Seguir entrenando'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Finalizar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await ref.read(activeWorkoutProvider.notifier).finishWorkout();
    ref.read(coachBroInteractionProvider.notifier).announceVariantSwitch(null);

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CoachBroCelebrationDialog(
        routineTitle: routineTitle,
        completedSets: completedSets,
        totalSets: totalSets,
        cardioCompleted: cardioDone,
      ),
    );

    if (!context.mounted) return;
    Navigator.of(context).pop();
  }
}
