import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/unit_converter.dart';
import '../../../../domain/models/coach_bro_models.dart';
import '../../../../domain/models/workout_models.dart';
import '../../../providers/workout_providers.dart';
import '../../../widgets/gymbro_exercise_modal.dart';
import 'variant_selector_sheet.dart';

class ExerciseLoggerCard extends StatefulWidget {
  const ExerciseLoggerCard({
    super.key,
    required this.exercise,
    required this.selectedVariant,
    required this.unit,
    required this.sets,
    required this.history,
    required this.exerciseNote,
    required this.onVariantChanged,
    required this.onSetUpdated,
    required this.onAddSet,
    required this.onNoteChanged,
  });

  final RoutineExercise exercise;
  final ExerciseVariant? selectedVariant;
  final WeightUnit unit;
  final List<EditableSetRow> sets;
  final ExerciseHistoryEntry? history;
  final String exerciseNote;
  final ValueChanged<ExerciseVariant?> onVariantChanged;
  final void Function({
    required int setNumber,
    double? weight,
    int? reps,
    bool? completed,
  }) onSetUpdated;
  final VoidCallback onAddSet;
  final ValueChanged<String> onNoteChanged;

  @override
  State<ExerciseLoggerCard> createState() => _ExerciseLoggerCardState();
}

class _ExerciseLoggerCardState extends State<ExerciseLoggerCard> {
  bool _showNoteField = false;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.exerciseNote);
    _showNoteField = widget.exerciseNote.isNotEmpty;
  }

  @override
  void didUpdateWidget(covariant ExerciseLoggerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exerciseNote != widget.exerciseNote &&
        _noteController.text != widget.exerciseNote) {
      _noteController.text = widget.exerciseNote;
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _openVariantSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (_) => VariantSelectorSheet(
        exercise: widget.exercise,
        selectedVariant: widget.selectedVariant,
        onSelected: widget.onVariantChanged,
      ),
    );
  }

  void _openExerciseDemoModal() {
    GymBroExerciseModal.show(
      context,
      exercise: widget.exercise,
      selectedVariant: widget.selectedVariant,
      onOpenVariants:
          widget.exercise.variants.isNotEmpty ? _openVariantSheet : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeName = widget.selectedVariant?.name ?? widget.exercise.name;
    final usingVariant = widget.selectedVariant != null;
    final completedCount = widget.sets.where((s) => s.completed).length;
    final exerciseAsset = CoachBroExerciseArt.assetForExercise(activeName);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Ilustración de referencia del ejercicio o variante activa
                GestureDetector(
                  onTap: _openExerciseDemoModal,
                  child: Stack(
                    children: [
                      Container(
                        width: 74,
                        height: 74,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: usingVariant
                                ? AppColors.neonGreen
                                : AppColors.border,
                            width: usingVariant ? 1.5 : 1.2,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: Image.asset(
                              exerciseAsset,
                              key: ValueKey<String>(exerciseAsset),
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.fitness_center_rounded,
                                color: AppColors.ink,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 3,
                        bottom: 3,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: AppColors.ink,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.open_in_full_rounded,
                            color: Colors.white,
                            size: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _Badge(
                            label:
                                '${widget.exercise.targetSets} × ${widget.exercise.targetReps}',
                            color: AppColors.neonGreen,
                          ),
                          _Badge(
                            label: '${widget.exercise.restSeconds}s desc.',
                            color: AppColors.textSecondary,
                          ),
                          if (widget.exercise.isSuperset)
                            const _Badge(
                              label: 'SUPERSERIE',
                              color: AppColors.electricCyan,
                            ),
                          if (widget.exercise.isDropSetLast)
                            const _Badge(
                              label: 'DROP SET FINAL',
                              color: AppColors.athleticAmber,
                            ),
                          if (usingVariant)
                            const _Badge(
                              label: 'VARIANTE ACTIVA',
                              color: AppColors.athleticAmber,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        activeName,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (usingVariant) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Plan original: ${widget.exercise.name}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$completedCount/${widget.sets.length}',
                  style: TextStyle(
                    color: completedCount == widget.sets.length &&
                            widget.sets.isNotEmpty
                        ? AppColors.neonGreen
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
            ),

            // Referencia histórica en vivo para sobrecarga progresiva
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: widget.history != null
                      ? AppColors.electricCyan.withValues(alpha: 0.35)
                      : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 16,
                    color: widget.history != null
                        ? AppColors.electricCyan
                        : AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.history?.summaryText ??
                          'Primera sesión registrada — establece tu marca base.',
                      style: TextStyle(
                        color: widget.history != null
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (widget.exercise.technicalNotes != null) ...[
              const SizedBox(height: 8),
              Text(
                widget.exercise.technicalNotes!,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],

            // Botones de Variante y Nota rápida
            const SizedBox(height: 10),
            Row(
              children: [
                if (widget.exercise.variants.isNotEmpty)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: usingVariant
                          ? AppColors.athleticAmber
                          : AppColors.textPrimary,
                      side: BorderSide(
                        color: usingVariant
                            ? AppColors.athleticAmber
                            : AppColors.border,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: _openVariantSheet,
                    icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                    label: Text(
                      usingVariant
                          ? 'Cambiar variante'
                          : 'Cambiar a Variante (${widget.exercise.variants.length})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                const Spacer(),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => setState(() => _showNoteField = !_showNoteField),
                  icon: const Icon(Icons.sticky_note_2_outlined, size: 16),
                  label: const Text('Nota', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),

            if (_showNoteField) ...[
              const SizedBox(height: 6),
              TextField(
                controller: _noteController,
                onChanged: widget.onNoteChanged,
                decoration: const InputDecoration(
                  hintText: 'Ej: Asiento nivel 4, pausa controlada...',
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 13),
              ),
            ],

            const SizedBox(height: 12),
            // Encabezado de tabla de series
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  const SizedBox(
                    width: 34,
                    child: Text(
                      'SET',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'PESO (${widget.unit.label.toUpperCase()})',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'REPS',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 44,
                    child: Center(
                      child: Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            for (final setRow in widget.sets)
              _SetInputRow(
                key: ValueKey(
                  '${widget.exercise.id}_${setRow.setNumber}_${widget.unit.label}',
                ),
                row: setRow,
                isDropSet: widget.exercise.isDropSetLast &&
                    setRow.setNumber == widget.sets.length,
                onChanged: ({weight, reps, completed}) => widget.onSetUpdated(
                  setNumber: setRow.setNumber,
                  weight: weight,
                  reps: reps,
                  completed: completed,
                ),
              ),

            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.neonGreen,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: widget.onAddSet,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text(
                  'Añadir serie',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetInputRow extends StatefulWidget {
  const _SetInputRow({
    super.key,
    required this.row,
    required this.isDropSet,
    required this.onChanged,
  });

  final EditableSetRow row;
  final bool isDropSet;
  final void Function({double? weight, int? reps, bool? completed}) onChanged;

  @override
  State<_SetInputRow> createState() => _SetInputRowState();
}

class _SetInputRowState extends State<_SetInputRow> {
  late final TextEditingController _weightCtrl;
  late final TextEditingController _repsCtrl;

  @override
  void initState() {
    super.initState();
    _weightCtrl = TextEditingController(
      text: widget.row.weight > 0 ? _formatNum(widget.row.weight) : '',
    );
    _repsCtrl = TextEditingController(
      text: widget.row.reps > 0 ? widget.row.reps.toString() : '',
    );
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _repsCtrl.dispose();
    super.dispose();
  }

  String _formatNum(double value) =>
      value % 1 == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final completed = widget.row.completed;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: completed
            ? AppColors.neonGreen.withValues(alpha: 0.1)
            : AppColors.surfaceVariant.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: completed
              ? AppColors.neonGreen.withValues(alpha: 0.5)
              : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Text(
                  '${widget.row.setNumber}',
                  style: TextStyle(
                    color: completed
                        ? AppColors.neonGreen
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                if (widget.isDropSet)
                  const Text(
                    'DROP',
                    style: TextStyle(
                      color: AppColors.athleticAmber,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: TextField(
              controller: _weightCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
              decoration: const InputDecoration(
                hintText: '0',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 9,
                ),
              ),
              onChanged: (value) {
                final parsed =
                    double.tryParse(value.replaceAll(',', '.')) ?? 0.0;
                widget.onChanged(weight: parsed);
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _repsCtrl,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
              decoration: const InputDecoration(
                hintText: '0',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 9,
                ),
              ),
              onChanged: (value) {
                final parsed = int.tryParse(value) ?? 0;
                widget.onChanged(reps: parsed);
              },
            ),
          ),
          SizedBox(
            width: 44,
            child: Checkbox(
              value: completed,
              activeColor: AppColors.neonGreen,
              checkColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              onChanged: (val) {
                final w = double.tryParse(
                      _weightCtrl.text.replaceAll(',', '.'),
                    ) ??
                    widget.row.weight;
                final r = int.tryParse(_repsCtrl.text) ?? widget.row.reps;
                widget.onChanged(
                  weight: w,
                  reps: r,
                  completed: val ?? false,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
