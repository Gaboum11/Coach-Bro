import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../domain/models/coach_bro_models.dart';
import '../../../../domain/models/workout_models.dart';

/// BottomSheet para seleccionar ejercicio principal o una variante disponible
/// cuando una máquina está ocupada en el gimnasio, mostrando la ilustración de
/// cada opción.
class VariantSelectorSheet extends StatelessWidget {
  const VariantSelectorSheet({
    super.key,
    required this.exercise,
    required this.selectedVariant,
    required this.onSelected,
  });

  final RoutineExercise exercise;
  final ExerciseVariant? selectedVariant;
  final ValueChanged<ExerciseVariant?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Cambiar a Variante',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Se guardará exactamente qué variante ejecutaste hoy en tu historial.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            _VariantTile(
              title: exercise.name,
              subtitle: 'Ejercicio principal del plan',
              assetPath: CoachBroExerciseArt.assetForExercise(exercise.name),
              selected: selectedVariant == null,
              onTap: () {
                onSelected(null);
                Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: 10),
            for (final variant in exercise.variants) ...[
              _VariantTile(
                title: variant.name,
                subtitle: variant.notes ?? 'Variante alternativa equivalente',
                assetPath: CoachBroExerciseArt.assetForExercise(variant.name),
                selected: selectedVariant?.id == variant.id,
                onTap: () {
                  onSelected(variant);
                  Navigator.of(context).pop();
                },
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _VariantTile extends StatelessWidget {
  const _VariantTile({
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String assetPath;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected ? AppColors.neonGreen : AppColors.border;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.neonGreenSoft : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected
                      ? AppColors.neonGreen.withValues(alpha: 0.45)
                      : AppColors.border,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset(
                  assetPath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.fitness_center_rounded,
                    color: AppColors.ink,
                    size: 26,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? AppColors.neonGreen : AppColors.textMuted,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
