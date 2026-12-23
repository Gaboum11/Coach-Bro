import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import '../../domain/models/workout_models.dart';
import 'gymbro_floating_modal.dart';

/// Modal flotante limpio con la ilustración de GymBro transformado en la
/// máquina del ejercicio, consejo de técnica y cambio rápido a variante.
class GymBroExerciseModal extends StatelessWidget {
  const GymBroExerciseModal({
    super.key,
    required this.exercise,
    this.selectedVariant,
    this.onOpenVariants,
  });

  final RoutineExercise exercise;
  final ExerciseVariant? selectedVariant;
  final VoidCallback? onOpenVariants;

  static Future<void> show(
    BuildContext context, {
    required RoutineExercise exercise,
    ExerciseVariant? selectedVariant,
    VoidCallback? onOpenVariants,
  }) {
    return showGymBroFloatingModal<void>(
      context: context,
      builder: (_) => GymBroExerciseModal(
        exercise: exercise,
        selectedVariant: selectedVariant,
        onOpenVariants: onOpenVariants,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeName = selectedVariant?.name ?? exercise.name;
    final assetPath = CoachBroExerciseArt.assetForExercise(activeName);
    final cue = CoachBroExerciseArt.cueForExercise(activeName);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GymBroStage(
          size: 168,
          child: Image.asset(
            assetPath,
            width: 158,
            height: 158,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.fitness_center_rounded,
              size: 64,
              color: AppColors.ink,
            ),
          ),
        ),
        const SizedBox(height: 12),

        Text(
          activeName,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        if (selectedVariant != null) ...[
          const SizedBox(height: 4),
          Text(
            'Variante de: ${exercise.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.neonGreenDim,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          '${exercise.targetSets} series × ${exercise.targetReps} reps  ·  ${exercise.restSeconds}s descanso',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Técnica clave',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                cue,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              if (selectedVariant?.notes != null &&
                  selectedVariant!.notes!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  selectedVariant!.notes!,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ] else if (exercise.technicalNotes != null &&
                  exercise.technicalNotes!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  exercise.technicalNotes!,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        GymBroModalPrimaryButton(
          label: 'Listo',
          onPressed: () => Navigator.of(context).pop(),
        ),
        if (exercise.variants.isNotEmpty && onOpenVariants != null) ...[
          const SizedBox(height: 6),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              textStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () {
              Navigator.of(context).pop();
              onOpenVariants?.call();
            },
            child: const Text('Cambiar a otra máquina / variante'),
          ),
        ],
      ],
    );
  }
}
