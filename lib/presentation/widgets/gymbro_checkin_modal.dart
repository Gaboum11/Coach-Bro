import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import '../../domain/models/workout_models.dart';
import 'coach_bro_banner.dart';
import 'gymbro_floating_modal.dart';

/// Modal flotante limpio para conversar con GymBro y recibir una
/// recomendación según cómo te sientes hoy.
class GymBroCheckInModal extends StatefulWidget {
  const GymBroCheckInModal({
    super.key,
    this.recommendedDay,
    this.remainingProteinG = 180,
    this.onStartWorkout,
    this.onOpenNutrition,
    this.onOpenRoutine,
    this.onOpenTour,
  });

  final RoutineDay? recommendedDay;
  final double remainingProteinG;
  final VoidCallback? onStartWorkout;
  final VoidCallback? onOpenNutrition;
  final VoidCallback? onOpenRoutine;
  final VoidCallback? onOpenTour;

  static Future<void> show(
    BuildContext context, {
    RoutineDay? recommendedDay,
    double remainingProteinG = 180,
    VoidCallback? onStartWorkout,
    VoidCallback? onOpenNutrition,
    VoidCallback? onOpenRoutine,
    VoidCallback? onOpenTour,
  }) {
    return showGymBroFloatingModal<void>(
      context: context,
      builder: (_) => GymBroCheckInModal(
        recommendedDay: recommendedDay,
        remainingProteinG: remainingProteinG,
        onStartWorkout: onStartWorkout,
        onOpenNutrition: onOpenNutrition,
        onOpenRoutine: onOpenRoutine,
        onOpenTour: onOpenTour,
      ),
    );
  }

  @override
  State<GymBroCheckInModal> createState() => _GymBroCheckInModalState();
}

enum _UserVibe { none, energized, tired, crowded }

class _GymBroCheckInModalState extends State<GymBroCheckInModal> {
  _UserVibe _selectedVibe = _UserVibe.none;

  String get _timeTitle {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buenos días, bro';
    if (hour < 19) return '¿Cómo vamos hoy?';
    return 'Buenas noches, crack';
  }

  CoachBroMood get _currentMood => switch (_selectedVibe) {
        _UserVibe.none => CoachBroMood.greeting,
        _UserVibe.energized => CoachBroMood.hype,
        _UserVibe.tired => CoachBroMood.thumbsUp,
        _UserVibe.crowded => CoachBroMood.whistle,
      };

  String get _speechText {
    final dayTitle = widget.recommendedDay?.title ?? 'tu entreno de hoy';
    final prot = widget.remainingProteinG.clamp(0, 999).toStringAsFixed(0);
    return switch (_selectedVibe) {
      _UserVibe.none =>
        'Hoy toca $dayTitle y te faltan ${prot}g de proteína. Cuéntame cómo llegas.',
      _UserVibe.energized =>
        '¡Esa es la actitud! Vamos por +1 rep o un poco más de peso en $dayTitle.',
      _UserVibe.tired =>
        'Cumplir en los días pesados es lo que marca la diferencia. Técnica limpia y asegura tus ${prot}g de proteína.',
      _UserVibe.crowded =>
        'Sin problema: cada ejercicio trae variantes listas en un toque para que no pierdas el ritmo.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GymBroStage(
          size: 148,
          child: CoachBroAvatar(
            mood: _currentMood,
            size: 140,
            frameless: true,
          ),
        ),
        const SizedBox(height: 12),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Column(
            key: ValueKey(_selectedVibe),
            children: [
              Text(
                _timeTitle,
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
                _speechText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Opciones limpias estilo iOS
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _VibeChip(
              label: 'Con toda la energía',
              selected: _selectedVibe == _UserVibe.energized,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedVibe = _UserVibe.energized);
              },
            ),
            _VibeChip(
              label: 'Cansado pero cumplo',
              selected: _selectedVibe == _UserVibe.tired,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedVibe = _UserVibe.tired);
              },
            ),
            _VibeChip(
              label: 'Gym lleno hoy',
              selected: _selectedVibe == _UserVibe.crowded,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedVibe = _UserVibe.crowded);
              },
            ),
          ],
        ),
        const SizedBox(height: 22),

        GymBroModalPrimaryButton(
          label: switch (_selectedVibe) {
            _UserVibe.tired => 'Revisar proteína de hoy',
            _UserVibe.crowded => 'Ver Rutina y Variantes',
            _UserVibe.none || _UserVibe.energized => 'Iniciar entreno',
          },
          onPressed: () {
            Navigator.of(context).pop();
            switch (_selectedVibe) {
              case _UserVibe.tired:
                widget.onOpenNutrition?.call();
              case _UserVibe.crowded:
                widget.onOpenRoutine?.call();
              case _UserVibe.none:
              case _UserVibe.energized:
                widget.onStartWorkout?.call();
            }
          },
        ),
        if (widget.onOpenTour != null) ...[
          const SizedBox(height: 6),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textMuted,
              textStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () {
              Navigator.of(context).pop();
              widget.onOpenTour?.call();
            },
            child: const Text('Ver recorrido de la app'),
          ),
        ],
      ],
    );
  }
}

class _VibeChip extends StatelessWidget {
  const _VibeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1E2226) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
