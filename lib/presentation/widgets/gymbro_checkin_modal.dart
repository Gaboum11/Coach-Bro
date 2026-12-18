import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import '../../domain/models/workout_models.dart';
import 'coach_bro_banner.dart';

/// Modal interactivo estilo Duolingo: "Habla con GymBro".
/// Saluda al usuario según la hora, pregunta cómo se siente hoy y responde
/// con consejos personalizados y acciones directas.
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

  @override
  State<GymBroCheckInModal> createState() => _GymBroCheckInModalState();
}

enum _UserVibe { none, energized, tired, crowded }

class _GymBroCheckInModalState extends State<GymBroCheckInModal> {
  _UserVibe _selectedVibe = _UserVibe.none;

  String get _timeGreeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return '¡Buenos días, bro!';
    if (hour < 19) return '¡Qué onda, máquina!';
    return '¡Buenas noches, crack!';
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
        '$_timeGreeting Hoy toca $dayTitle y te faltan ${prot}g de proteína. ¿Cómo te sientes hoy?',
      _UserVibe.energized =>
        '¡Esa es la actitud! Vamos a buscar +1 rep o +2.5 kg en $dayTitle. ¡Yo llevo tus marcas y tu descanso!',
      _UserVibe.tired =>
        'Cero culpa, bro. Cumplir en los días pesados es lo que construye el físico. Haz tus series con buena técnica y asegura tus ${prot}g de proteína.',
      _UserVibe.crowded =>
        '¡Cero excusas si el gym está lleno! Cada ejercicio tiene botón "Cambiar a Variante" y mis dibujos de técnica para adaptarte al instante.',
    };
  }

  @override
  Widget build(BuildContext context) {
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
            const SizedBox(height: 18),

            // Globo de diálogo superior estilo Duolingo
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border, width: 1.4),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Column(
                  key: ValueKey(_selectedVibe),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.neonGreen,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'GYMBRO',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (widget.onOpenTour != null)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                            ),
                            onPressed: () {
                              Navigator.of(context).pop();
                              widget.onOpenTour?.call();
                            },
                            icon: const Icon(Icons.explore_outlined, size: 15),
                            label: const Text(
                              'Recorrido',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _speechText,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // GymBro grande y sin recortes sobre lienzo blanco
            CoachBroAvatar(
              mood: _currentMood,
              size: 148,
              frameless: true,
            ),

            const SizedBox(height: 14),

            // Opciones interactivas para responderle a GymBro
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _VibeChip(
                  label: 'Con toda la energía',
                  icon: Icons.bolt_rounded,
                  selected: _selectedVibe == _UserVibe.energized,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedVibe = _UserVibe.energized);
                  },
                ),
                _VibeChip(
                  label: 'Cansado pero cumplo',
                  icon: Icons.self_improvement_rounded,
                  selected: _selectedVibe == _UserVibe.tired,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedVibe = _UserVibe.tired);
                  },
                ),
                _VibeChip(
                  label: 'Gym lleno hoy',
                  icon: Icons.swap_horiz_rounded,
                  selected: _selectedVibe == _UserVibe.crowded,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedVibe = _UserVibe.crowded);
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Acción principal contextual
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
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
                icon: Icon(
                  switch (_selectedVibe) {
                    _UserVibe.tired => Icons.restaurant_rounded,
                    _UserVibe.crowded => Icons.calendar_today_rounded,
                    _UserVibe.none || _UserVibe.energized =>
                      Icons.fitness_center_rounded,
                  },
                  size: 18,
                ),
                label: Text(
                  switch (_selectedVibe) {
                    _UserVibe.tired => 'Revisar mi proteína de hoy',
                    _UserVibe.crowded => 'Ver Rutina y Variantes',
                    _UserVibe.none || _UserVibe.energized =>
                      '¡Vamos a entrenar!',
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VibeChip extends StatelessWidget {
  const _VibeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.neonGreen : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.neonGreen : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? Colors.white : AppColors.neonGreenDim,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
