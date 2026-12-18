import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/coach_bro_models.dart';
import '../../../domain/models/workout_models.dart';
import '../../providers/coach_bro_providers.dart';
import '../../providers/workout_providers.dart';
import '../../widgets/coach_bro_banner.dart';
import 'active_workout_screen.dart';

class RoutineOverviewScreen extends ConsumerWidget {
  const RoutineOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daysAsync = ref.watch(routineDaysProvider);
    final recommendedAsync = ref.watch(recommendedRoutineDayProvider);
    final activeState = ref.watch(activeWorkoutProvider);
    final coachInteraction = ref.watch(coachBroInteractionProvider);

    final coachMessage = CoachBroDialogueEngine.forRoutineOverview(
      recommendedDay: recommendedAsync.asData?.value,
      hasActiveSession: activeState.hasActiveSession,
      tapCycle: coachInteraction.routineTapCount,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rutina 5 Días'),
        actions: [
          if (activeState.hasActiveSession)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.athleticAmber,
                  foregroundColor: const Color(0xFF1A1000),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              CoachBroBanner(
                coachMessage: coachMessage,
                compact: true,
                onPoke: () =>
                    ref.read(coachBroInteractionProvider.notifier).pokeRoutine(),
              ),
              const SizedBox(height: 14),
              for (final day in days) ...[
                _RoutineDayCard(
                  day: day,
                  isRecommended: day.id == recommendedId,
                  isRunning: activeState.routineDay?.id == day.id &&
                      activeState.hasActiveSession,
                  onStart: () async {
                    await ref
                        .read(activeWorkoutProvider.notifier)
                        .startOrResumeDay(day);
                    if (context.mounted) {
                      _openActiveWorkout(context);
                    }
                  },
                ),
                const SizedBox(height: 14),
              ],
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

class _RoutineDayCard extends StatelessWidget {
  const _RoutineDayCard({
    required this.day,
    required this.isRecommended,
    required this.isRunning,
    required this.onStart,
  });

  final RoutineDay day;
  final bool isRecommended;
  final bool isRunning;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final borderColor = isRunning
        ? AppColors.athleticAmber
        : isRecommended
            ? AppColors.neonGreen
            : AppColors.border;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: borderColor, width: isRecommended ? 1.4 : 1),
      ),
      child: ExpansionTile(
        initiallyExpanded: isRecommended || isRunning,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                  fontSize: 16,
                ),
              ),
            ),
            if (isRunning)
              _Pill(label: 'EN CURSO', color: AppColors.athleticAmber)
            else if (isRecommended)
              _Pill(label: 'TOCA HOY', color: AppColors.neonGreen),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${day.focus} • ${day.exercises.length} bloques',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
        children: [
          for (final ex in day.exercises) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.neonGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                            color: AppColors.neonGreen,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (ex.variants.isNotEmpty)
                          Text(
                            'Variantes: ${ex.variants.map((v) => v.name).join(' / ')}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                      ],
                    ),
                  ),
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
                color: AppColors.athleticAmber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.athleticAmber.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: AppColors.athleticAmber,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Finisher Cardio: ${day.cardioFinisher}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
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
                isRunning ? Icons.play_arrow_rounded : Icons.fitness_center,
              ),
              label: Text(
                isRunning ? 'Continuar Entrenamiento' : 'Iniciar ${day.title}',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
