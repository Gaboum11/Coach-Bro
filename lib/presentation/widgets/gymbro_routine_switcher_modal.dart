import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../data/database/routine_templates.dart';
import '../../domain/models/coach_bro_models.dart';
import '../../domain/models/workout_models.dart';
import 'coach_bro_banner.dart';
import 'gymbro_floating_modal.dart';

/// Modal flotante limpio con dos modos:
/// 1) Cambiar entre rutinas completas (preservando todo el historial y PRs).
/// 2) Análisis de rutina por GymBro (volumen semanal por músculo + recomendador
///    según días disponibles y objetivo).
class GymBroRoutineSwitcherModal extends StatefulWidget {
  const GymBroRoutineSwitcherModal({
    super.key,
    required this.activeTemplateId,
    required this.currentDays,
    required this.onSelectTemplate,
    this.initialTab = 0,
  });

  final String activeTemplateId;
  final List<RoutineDay> currentDays;
  final ValueChanged<RoutineTemplate> onSelectTemplate;
  final int initialTab;

  static Future<void> show(
    BuildContext context, {
    required String activeTemplateId,
    required List<RoutineDay> currentDays,
    required ValueChanged<RoutineTemplate> onSelectTemplate,
    int initialTab = 0,
  }) {
    return showGymBroFloatingModal<void>(
      context: context,
      builder: (_) => GymBroRoutineSwitcherModal(
        activeTemplateId: activeTemplateId,
        currentDays: currentDays,
        onSelectTemplate: onSelectTemplate,
        initialTab: initialTab,
      ),
    );
  }

  @override
  State<GymBroRoutineSwitcherModal> createState() =>
      _GymBroRoutineSwitcherModalState();
}

enum _TrainingGoal { recomp, hypertrophy, strength }

class _GymBroRoutineSwitcherModalState
    extends State<GymBroRoutineSwitcherModal> {
  late int _tabIndex;
  late String _selectedTemplateId;
  int _availableDays = 5;
  _TrainingGoal _goal = _TrainingGoal.recomp;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
    _selectedTemplateId = widget.activeTemplateId;
  }

  Map<String, int> _computeWeeklyVolume(List<RoutineDay> days) {
    final sets = <String, int>{
      'Pecho': 0,
      'Espalda': 0,
      'Pierna': 0,
      'Hombros': 0,
      'Brazos': 0,
      'Core': 0,
    };
    for (final day in days) {
      for (final ex in day.exercises) {
        final n = ex.name.toLowerCase();
        if (n.contains('core') || n.contains('plancha') || n.contains('rueda')) {
          sets['Core'] = sets['Core']! + ex.targetSets;
        } else if (n.contains('sentadilla') ||
            n.contains('prensa') ||
            n.contains('peso muerto') ||
            n.contains('cuádriceps') ||
            n.contains('femoral') ||
            n.contains('talones') ||
            n.contains('gemelos') ||
            n.contains('zancadas')) {
          sets['Pierna'] = sets['Pierna']! + ex.targetSets;
        } else if (n.contains('militar') ||
            n.contains('laterales') ||
            n.contains('face pull') ||
            n.contains('pájaros') ||
            n.contains('trapecio')) {
          sets['Hombros'] = sets['Hombros']! + ex.targetSets;
        } else if (n.contains('jalón') ||
            n.contains('remo') ||
            n.contains('pull-over') ||
            n.contains('dominadas')) {
          sets['Espalda'] = sets['Espalda']! + ex.targetSets;
        } else if (n.contains('press') ||
            n.contains('fondos') ||
            n.contains('aperturas') ||
            n.contains('peck deck')) {
          sets['Pecho'] = sets['Pecho']! + ex.targetSets;
        }
        if (n.contains('curl') ||
            n.contains('bíceps') ||
            n.contains('tríceps') ||
            n.contains('francés')) {
          sets['Brazos'] = sets['Brazos']! + ex.targetSets;
        }
      }
    }
    return sets;
  }

  RoutineTemplate get _recommendedTemplate {
    if (_availableDays <= 3) {
      return _goal == _TrainingGoal.hypertrophy
          ? routineTemplateById('ppl_3d')
          : routineTemplateById('fullbody_3d');
    }
    if (_availableDays == 4) {
      return routineTemplateById('upper_lower_4d');
    }
    if (_availableDays >= 6) {
      return routineTemplateById('ppl_3d');
    }
    return routineTemplateById('recomp_5d');
  }

  String _recommendationReason(RoutineTemplate rec) {
    final goalLabel = switch (_goal) {
      _TrainingGoal.recomp => 'recomposición corporal',
      _TrainingGoal.hypertrophy => 'hipertrofia máxima',
      _TrainingGoal.strength => 'ganar fuerza y masa',
    };
    return 'Con $_availableDays días/semana y foco en $goalLabel, "${rec.name}" optimiza tu volumen semanal y recuperación sin sobreentrenar.';
  }

  @override
  Widget build(BuildContext context) {
    final volume = _computeWeeklyVolume(widget.currentDays);
    final totalWeeklySets = volume.values.fold<int>(0, (a, b) => a + b);
    final rec = _recommendedTemplate;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Selector de pestaña minimalista
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F3F6),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              _SegmentTab(
                label: 'Cambiar rutina',
                selected: _tabIndex == 0,
                onTap: () => setState(() => _tabIndex = 0),
              ),
              _SegmentTab(
                label: 'Análisis GymBro',
                selected: _tabIndex == 1,
                onTap: () => setState(() => _tabIndex = 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_tabIndex == 0) ...[
          const Text(
            'Elige tu plan de entrenamiento',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Cambiar de rutina nunca borra tus entrenos previos ni tus PRs.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          for (final template in kRoutineTemplates) ...[
            _TemplateCard(
              template: template,
              isActive: template.id == widget.activeTemplateId,
              isSelected: template.id == _selectedTemplateId,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedTemplateId = template.id);
              },
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 10),
          GymBroModalPrimaryButton(
            label: _selectedTemplateId == widget.activeTemplateId
                ? 'Mantener rutina actual'
                : 'Activar "${routineTemplateById(_selectedTemplateId).name}"',
            onPressed: () {
              final chosen = routineTemplateById(_selectedTemplateId);
              if (chosen.id != widget.activeTemplateId) {
                widget.onSelectTemplate(chosen);
              }
              Navigator.of(context).pop();
            },
          ),
        ] else ...[
          // Pestaña 2: Análisis de rutina por GymBro
          Row(
            children: [
              const CoachBroAvatar(
                mood: CoachBroMood.thumbsUp,
                size: 64,
                frameless: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Análisis de tu rutina actual',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$totalWeeklySets series semanales repartidas en ${widget.currentDays.length} días.',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Volumen semanal por grupo muscular
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F7F9),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in volume.entries)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      '${entry.key}: ${entry.value}s',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Selector rápido de días disponibles y objetivo para recomendar
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '¿Cuántos días puedes entrenar esta semana?',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final d in [3, 4, 5, 6])
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: d == 6 ? 0 : 6),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _availableDays = d);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: _availableDays == d
                              ? const Color(0xFF1E2226)
                              : const Color(0xFFF1F3F6),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Center(
                          child: Text(
                            '$d días',
                            style: TextStyle(
                              color: _availableDays == d
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final g in _TrainingGoal.values)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: g == _TrainingGoal.strength ? 0 : 6,
                    ),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _goal = g);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _goal == g
                              ? AppColors.neonGreenSoft
                              : const Color(0xFFF6F7F9),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: _goal == g
                                ? AppColors.neonGreen
                                : Colors.transparent,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            switch (g) {
                              _TrainingGoal.recomp => 'Recomp',
                              _TrainingGoal.hypertrophy => 'Hipertrofia',
                              _TrainingGoal.strength => 'Fuerza',
                            },
                            style: TextStyle(
                              color: _goal == g
                                  ? AppColors.neonGreenDim
                                  : AppColors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Veredicto de GymBro
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recomendación: ${rec.name}',
                  style: const TextStyle(
                    color: AppColors.neonGreenDim,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _recommendationReason(rec),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          GymBroModalPrimaryButton(
            label: rec.id == widget.activeTemplateId
                ? 'Ya tienes la rutina ideal'
                : 'Cambiar a ${rec.name}',
            onPressed: () {
              if (rec.id != widget.activeTemplateId) {
                widget.onSelectTemplate(rec);
              }
              Navigator.of(context).pop();
            },
          ),
        ],
      ],
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.textPrimary : AppColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.isActive,
    required this.isSelected,
    required this.onTap,
  });

  final RoutineTemplate template;
  final bool isActive;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF1E2226)
              : const Color(0xFFF6F7F9),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          template.name,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (isActive) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.neonGreen,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Activa',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${template.shortTag} · ${template.goalSummary}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.74)
                          : AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected ? AppColors.neonGreen : AppColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
