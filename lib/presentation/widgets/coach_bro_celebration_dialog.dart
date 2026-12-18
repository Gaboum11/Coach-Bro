import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import 'coach_bro_banner.dart';

/// Modal de celebración estilo Duolingo cuando completas un entrenamiento.
class CoachBroCelebrationDialog extends StatelessWidget {
  const CoachBroCelebrationDialog({
    super.key,
    required this.routineTitle,
    required this.completedSets,
    required this.totalSets,
    required this.cardioCompleted,
  });

  final String routineTitle;
  final int completedSets;
  final int totalSets;
  final bool cardioCompleted;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.neonGreen, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CoachBroAvatar(
              mood: CoachBroMood.celebrate,
              size: 112,
              accentColor: AppColors.athleticAmber,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.athleticAmber.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                '¡ENTRENO COMPLETADO!',
                style: TextStyle(
                  color: AppColors.athleticAmber,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '¡Bestial, bro!',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Sellaste $routineTitle. Ya guardé todas tus marcas y variantes offline para tu sobrecarga progresiva.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _StatChip(
                  icon: Icons.check_circle_rounded,
                  label: '$completedSets/$totalSets series',
                  color: AppColors.neonGreen,
                ),
                if (cardioCompleted) ...[
                  const SizedBox(width: 8),
                  const _StatChip(
                    icon: Icons.local_fire_department_rounded,
                    label: 'Cardio ✓',
                    color: AppColors.athleticAmber,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Siguiente paso: hidrátate y mete una buena carga de proteína post-entreno para recuperar a tope.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.bolt_rounded),
                label: const Text('¡Vamos por esa proteína!'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
