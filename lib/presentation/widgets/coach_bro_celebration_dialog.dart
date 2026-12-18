import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import 'coach_bro_banner.dart';
import 'gymbro_floating_modal.dart';

/// Modal flotante limpio de celebración cuando el usuario completa su entreno.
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

  static Future<void> show(
    BuildContext context, {
    required String routineTitle,
    required int completedSets,
    required int totalSets,
    required bool cardioCompleted,
  }) {
    return showGymBroFloatingModal<void>(
      context: context,
      builder: (_) => CoachBroCelebrationDialog(
        routineTitle: routineTitle,
        completedSets: completedSets,
        totalSets: totalSets,
        cardioCompleted: cardioCompleted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GymBroStage(
          size: 164,
          child: CoachBroAvatar(
            mood: CoachBroMood.celebrate,
            size: 156,
            frameless: true,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '¡Bestial, bro!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Completaste $routineTitle. Ahora hidrátate y asegura tu proteína para recuperarte al máximo.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _SummaryPill(label: '$completedSets/$totalSets series'),
            if (cardioCompleted) const _SummaryPill(label: 'Cardio ✓'),
          ],
        ),
        const SizedBox(height: 22),
        GymBroModalPrimaryButton(
          label: 'Listo',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
