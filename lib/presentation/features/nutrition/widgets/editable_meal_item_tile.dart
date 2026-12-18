import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../domain/models/nutrition_models.dart';

/// Tarjeta editable por ingrediente individual con ajuste rápido de gramos
/// (escalando macros proporcionalmente), edición completa y eliminación.
class EditableMealItemTile extends StatelessWidget {
  const EditableMealItemTile({
    super.key,
    required this.item,
    required this.onUpdated,
    required this.onRemoved,
  });

  final MealItem item;
  final ValueChanged<MealItem> onUpdated;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context) {
    final confidenceColor = switch (item.confidence.toLowerCase()) {
      'alta' || 'confirmada' => AppColors.neonGreen,
      'media' => AppColors.athleticAmber,
      _ => AppColors.coralRed,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.confidence == 'baja'
              ? AppColors.coralRed.withValues(alpha: 0.6)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: confidenceColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.confidence.toUpperCase(),
                  style: TextStyle(
                    color: confidenceColor,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Editar ingrediente',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                onPressed: () => _openEditDialog(context),
              ),
              IconButton(
                tooltip: 'Eliminar ingrediente',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: AppColors.coralRed,
                ),
                onPressed: onRemoved,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Porción: ${item.estimatedQuantity}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _MacroPill(
                label: '${item.calories} kcal',
                color: AppColors.textPrimary,
              ),
              _MacroPill(
                label: 'P ${item.proteinG.toStringAsFixed(1)}g',
                color: AppColors.neonGreen,
              ),
              _MacroPill(
                label: 'C ${item.carbsG.toStringAsFixed(1)}g',
                color: AppColors.electricCyan,
              ),
              _MacroPill(
                label: 'G ${item.fatG.toStringAsFixed(1)}g',
                color: AppColors.athleticAmber,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openEditDialog(BuildContext context) async {
    final nameCtrl = TextEditingController(text: item.name);
    final gramsCtrl = TextEditingController(
      text: (item.grams ?? MealItem.parseGramsFromText(item.estimatedQuantity))
              ?.toStringAsFixed(0) ??
          '',
    );
    final calCtrl = TextEditingController(text: item.calories.toString());
    final protCtrl = TextEditingController(text: item.proteinG.toString());
    final carbCtrl = TextEditingController(text: item.carbsG.toString());
    final fatCtrl = TextEditingController(text: item.fatG.toString());

    final result = await showDialog<MealItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Ajustar ingrediente'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: gramsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Gramos (g)',
                        hintText: 'Ej: 180',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () {
                      final newG = double.tryParse(gramsCtrl.text);
                      if (newG != null && newG > 0) {
                        final scaled = item.scaledToGrams(newG);
                        calCtrl.text = scaled.calories.toString();
                        protCtrl.text = scaled.proteinG.toString();
                        carbCtrl.text = scaled.carbsG.toString();
                        fatCtrl.text = scaled.fatG.toString();
                      }
                    },
                    child: const Text('Escalar'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: calCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Kcal'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: protCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Prot (g)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: carbCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Carbs (g)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: fatCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Grasa (g)'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final g = double.tryParse(gramsCtrl.text);
              Navigator.of(ctx).pop(
                item.copyWith(
                  name: nameCtrl.text.trim().isEmpty
                      ? item.name
                      : nameCtrl.text.trim(),
                  grams: g ?? item.grams,
                  estimatedQuantity: g != null
                      ? '${g.toStringAsFixed(0)} g'
                      : item.estimatedQuantity,
                  calories: int.tryParse(calCtrl.text) ?? item.calories,
                  proteinG: double.tryParse(protCtrl.text) ?? item.proteinG,
                  carbsG: double.tryParse(carbCtrl.text) ?? item.carbsG,
                  fatG: double.tryParse(fatCtrl.text) ?? item.fatG,
                  confidence: 'confirmada',
                ),
              );
            },
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );

    if (result != null) {
      onUpdated(result);
    }
  }
}

class _MacroPill extends StatelessWidget {
  const _MacroPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
