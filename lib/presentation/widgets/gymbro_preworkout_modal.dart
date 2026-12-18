import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import '../../domain/models/workout_models.dart';
import 'coach_bro_banner.dart';
import 'gymbro_floating_modal.dart';

/// Modal flotante limpio antes de arrancar un día de entrenamiento.
class GymBroPreWorkoutModal extends StatelessWidget {
  const GymBroPreWorkoutModal({
    super.key,
    required this.day,
  });

  final RoutineDay day;

  static Future<bool> show(BuildContext context, RoutineDay day) async {
    final result = await showGymBroFloatingModal<bool>(
      context: context,
      builder: (_) => GymBroPreWorkoutModal(day: day),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GymBroStage(
          size: 148,
          child: CoachBroAvatar(
            mood: CoachBroMood.hype,
            size: 140,
            frameless: true,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          day.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${day.exercises.length} ejercicios listos. Te mostraré tu marca anterior en cada uno y podrás cambiar de variante en un toque.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.45,
          ),
        ),
        if (day.cardioFinisher != null) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F7F9),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.directions_run_rounded,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Cardio final: ${day.cardioFinisher!}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        GymBroModalPrimaryButton(
          label: 'Comenzar sesión',
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 6),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textMuted,
            textStyle: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Ahora no'),
        ),
      ],
    );
  }
}
