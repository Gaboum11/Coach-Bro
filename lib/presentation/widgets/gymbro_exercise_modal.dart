import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import '../../domain/models/workout_models.dart';

/// Modal de técnica con ilustración grande de GymBro ejecutando el ejercicio,
/// notas técnicas y acceso rápido a variantes si la máquina está ocupada.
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

  @override
  Widget build(BuildContext context) {
    final activeName = selectedVariant?.name ?? exercise.name;
    final assetPath = CoachBroExerciseArt.assetForExercise(activeName);
    final cue = CoachBroExerciseArt.cueForExercise(activeName);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 16),

            // Ilustración grande de GymBro haciendo el ejercicio
            Container(
              width: 196,
              height: 196,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border, width: 1.4),
              ),
              child: Image.asset(
                assetPath,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.fitness_center_rounded,
                  size: 64,
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(height: 14),

            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                _InfoPill(
                  label: '${exercise.targetSets} × ${exercise.targetReps}',
                  filled: true,
                ),
                _InfoPill(label: '${exercise.restSeconds}s descanso'),
                if (selectedVariant != null)
                  const _InfoPill(label: 'Variante activa'),
              ],
            ),
            const SizedBox(height: 10),

            Text(
              activeName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 12),

            // Globo de consejo técnico de GymBro
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TIP DE GYMBRO',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    cue,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                  if (exercise.technicalNotes != null &&
                      exercise.technicalNotes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      exercise.technicalNotes!,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 18),
            Row(
              children: [
                if (exercise.variants.isNotEmpty && onOpenVariants != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onOpenVariants?.call();
                      },
                      icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                      label: const Text('Variante'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('¡Entendido!'),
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

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.label, this.filled = false});

  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? AppColors.ink : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: filled ? Colors.white : AppColors.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
