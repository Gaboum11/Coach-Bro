import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../domain/models/nutrition_models.dart';

class NutritionGoalsDialog extends StatefulWidget {
  const NutritionGoalsDialog({super.key, required this.initialGoals});

  final NutritionGoals initialGoals;

  @override
  State<NutritionGoalsDialog> createState() => _NutritionGoalsDialogState();
}

class _NutritionGoalsDialogState extends State<NutritionGoalsDialog> {
  late final TextEditingController _proteinCtrl;
  late final TextEditingController _caloriesCtrl;
  late final TextEditingController _carbsCtrl;
  late final TextEditingController _fatCtrl;
  late final TextEditingController _stepsCtrl;

  @override
  void initState() {
    super.initState();
    _proteinCtrl = TextEditingController(
      text: widget.initialGoals.proteinGoalG.toStringAsFixed(0),
    );
    _caloriesCtrl = TextEditingController(
      text: widget.initialGoals.caloriesGoal.toString(),
    );
    _carbsCtrl = TextEditingController(
      text: widget.initialGoals.carbsGoalG.toStringAsFixed(0),
    );
    _fatCtrl = TextEditingController(
      text: widget.initialGoals.fatGoalG.toStringAsFixed(0),
    );
    _stepsCtrl = TextEditingController(
      text: widget.initialGoals.dailyStepsGoal.toString(),
    );
  }

  @override
  void dispose() {
    _proteinCtrl.dispose();
    _caloriesCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    _stepsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Metas diarias'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _proteinCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Meta de Proteína (g)',
                helperText: 'Recomendado recomposición (~94.2 kg): 180g',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _caloriesCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Calorías (kcal)'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _carbsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Carbs (g)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _fatCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Grasas (g)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _stepsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Meta de Pasos'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              NutritionGoals(
                proteinGoalG:
                    double.tryParse(_proteinCtrl.text) ??
                    widget.initialGoals.proteinGoalG,
                caloriesGoal:
                    int.tryParse(_caloriesCtrl.text) ??
                    widget.initialGoals.caloriesGoal,
                carbsGoalG:
                    double.tryParse(_carbsCtrl.text) ??
                    widget.initialGoals.carbsGoalG,
                fatGoalG:
                    double.tryParse(_fatCtrl.text) ??
                    widget.initialGoals.fatGoalG,
                dailyStepsGoal:
                    int.tryParse(_stepsCtrl.text) ??
                    widget.initialGoals.dailyStepsGoal,
              ),
            );
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
