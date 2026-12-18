import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import '../../domain/models/workout_models.dart';
import 'coach_bro_banner.dart';
import 'gymbro_floating_modal.dart';

/// Modal flotante limpio para sincronizar qué día de la rutina (Día 1..5)
/// corresponde entrenar hoy.
class GymBroDaySyncModal extends StatefulWidget {
  const GymBroDaySyncModal({
    super.key,
    required this.days,
    required this.currentDayNumber,
    required this.onSelectDay,
  });

  final List<RoutineDay> days;
  final int currentDayNumber;
  final ValueChanged<int> onSelectDay;

  static Future<void> show(
    BuildContext context, {
    required List<RoutineDay> days,
    required int currentDayNumber,
    required ValueChanged<int> onSelectDay,
  }) {
    return showGymBroFloatingModal<void>(
      context: context,
      builder: (_) => GymBroDaySyncModal(
        days: days,
        currentDayNumber: currentDayNumber,
        onSelectDay: onSelectDay,
      ),
    );
  }

  @override
  State<GymBroDaySyncModal> createState() => _GymBroDaySyncModalState();
}

class _GymBroDaySyncModalState extends State<GymBroDaySyncModal> {
  late int _selectedDayNumber;

  @override
  void initState() {
    super.initState();
    _selectedDayNumber = widget.currentDayNumber;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GymBroStage(
          size: 118,
          child: CoachBroAvatar(
            mood: CoachBroMood.whistle,
            size: 110,
            frameless: true,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Sincroniza tu día de hoy',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Elige el día que vas a entrenar hoy y toda la app seguirá tu ciclo automáticamente.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13.5,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 16),

        for (final day in widget.days) ...[
          _DayOptionTile(
            day: day,
            selected: day.dayNumber == _selectedDayNumber,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedDayNumber = day.dayNumber);
            },
          ),
          const SizedBox(height: 8),
        ],

        const SizedBox(height: 10),
        GymBroModalPrimaryButton(
          label: 'Confirmar Día $_selectedDayNumber como hoy',
          onPressed: () {
            widget.onSelectDay(_selectedDayNumber);
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}

class _DayOptionTile extends StatelessWidget {
  const _DayOptionTile({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final RoutineDay day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1E2226) : const Color(0xFFF6F7F9),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.neonGreen
                    : Colors.white,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${day.dayNumber}',
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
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
                    day.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${day.exercises.length} ejercicios',
                    style: TextStyle(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.72)
                          : AppColors.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.neonGreen,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
