import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/models/coach_bro_models.dart';
import '../../../domain/models/nutrition_models.dart';
import '../../providers/coach_bro_providers.dart';
import '../../providers/database_provider.dart';
import '../../providers/nutrition_providers.dart';
import '../../widgets/coach_bro_banner.dart';
import '../../widgets/macro_progress_ring.dart';
import '../../widgets/section_header.dart';
import 'meal_scan_sheet.dart';
import 'weekly_nutrition_history_screen.dart';
import 'widgets/nutrition_goals_dialog.dart';

class NutritionScreen extends ConsumerWidget {
  const NutritionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dailyNutritionProvider);
    final frequentAsync = ref.watch(frequentFoodsProvider);
    final coachInteraction = ref.watch(coachBroInteractionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nutrición IA'),
        actions: [
          IconButton(
            tooltip: 'Historial semanal de comidas',
            icon: const Icon(Icons.calendar_view_week_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const WeeklyNutritionHistoryScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Configurar API Key de Gemini',
            icon: const Icon(Icons.key_rounded),
            onPressed: () => _openApiKeyDialog(context, ref),
          ),
          IconButton(
            tooltip: 'Configurar metas diarias',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () async {
              final currentGoals = await ref.read(nutritionGoalsProvider.future);
              if (!context.mounted) return;
              final updated = await showDialog<NutritionGoals>(
                context: context,
                builder: (_) => NutritionGoalsDialog(initialGoals: currentGoals),
              );
              if (updated != null) {
                await ref
                    .read(nutritionControllerProvider)
                    .updateGoals(updated);
              }
            },
          ),
        ],
      ),
      body: summaryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error cargando nutrición: $err')),
        data: (summary) {
          final coachMessage = CoachBroDialogueEngine.forNutrition(
            summary: summary,
            tapCycle: coachInteraction.nutritionTapCount,
          );
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(dailyNutritionProvider);
              ref.invalidate(weeklyNutritionHistoryProvider);
              ref.invalidate(frequentFoodsProvider);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
              children: [
                CoachBroBanner(
                  coachMessage: coachMessage,
                  compact: true,
                  onPoke: () => ref
                      .read(coachBroInteractionProvider.notifier)
                      .pokeNutrition(),
                ),
                const SizedBox(height: 14),
                // Resumen de Proteína y Macros del Día
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            MacroProgressRing(
                              consumedProteinG: summary.totalProteinG,
                              goalProteinG: summary.goals.proteinGoalG,
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    summary.remainingProteinG <= 0
                                        ? '¡Meta de proteína cumplida!'
                                        : 'Te faltan ${summary.remainingProteinG.toStringAsFixed(0)}g de proteína',
                                    style: TextStyle(
                                      color: summary.remainingProteinG <= 0
                                          ? AppColors.neonGreen
                                          : AppColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _MacroBarRow(
                                    label: 'Calorías',
                                    current: summary.totalCalories.toDouble(),
                                    goal: summary.goals.caloriesGoal.toDouble(),
                                    unit: 'kcal',
                                    color: AppColors.textPrimary,
                                  ),
                                  const SizedBox(height: 8),
                                  _MacroBarRow(
                                    label: 'Carbs',
                                    current: summary.totalCarbsG,
                                    goal: summary.goals.carbsGoalG,
                                    unit: 'g',
                                    color: AppColors.electricCyan,
                                  ),
                                  const SizedBox(height: 8),
                                  _MacroBarRow(
                                    label: 'Grasas',
                                    current: summary.totalFatG,
                                    goal: summary.goals.fatGoalG,
                                    unit: 'g',
                                    color: AppColors.athleticAmber,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: ElevatedButton.icon(
                                onPressed: () => _openScanner(context),
                                icon: const Icon(Icons.camera_alt_rounded, size: 18),
                                label: const Text('Escanear Comida'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const WeeklyNutritionHistoryScreen(),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.calendar_view_week_rounded,
                                  size: 17,
                                ),
                                label: const Text('Semana'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Alimentos Frecuentes (1 toque sin API)
                frequentAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (foods) {
                    if (foods.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        const SectionHeader(
                          title: 'Alimentos Frecuentes',
                          subtitle: 'Añade en 1 toque sin consumir llamadas a IA',
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 92,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: foods.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 10),
                            itemBuilder: (context, idx) {
                              final food = foods[idx];
                              return _FrequentFoodCard(
                                food: food,
                                onTap: () =>
                                    _quickAddDialog(context, ref, food),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 22),
                SectionHeader(
                  title: 'Comidas de Hoy',
                  subtitle: '${summary.meals.length} registros guardados offline',
                ),
                const SizedBox(height: 10),

                if (summary.meals.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.restaurant_menu_rounded,
                            size: 36,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Sin comidas registradas hoy',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Usa "Escanear Comida" para analizar tu plato con Gemini o registrar ingredientes manualmente.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final meal in summary.meals) ...[
                    _MealCard(
                      meal: meal,
                      onDelete: () async {
                        if (meal.id != null) {
                          await ref
                              .read(nutritionControllerProvider)
                              .deleteMeal(meal.id!);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _openScanner(BuildContext context, {MealType? mealType}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MealScanScreen(initialMealType: mealType),
      ),
    );
  }

  Future<void> _openApiKeyDialog(BuildContext context, WidgetRef ref) async {
    final db = ref.read(appDatabaseProvider);
    final existing = await db.getSetting('gemini_api_key') ?? '';
    final ctrl = TextEditingController(text: existing);

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('API Key de Gemini'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Se guarda localmente en tu teléfono (SQLite) para analizar tus fotos de comidas con gemini-3.5-flash-lite.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Clave de Google AI Studio',
                hintText: 'AQ. ...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              await db.setSetting('gemini_api_key', ctrl.text.trim());
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('API Key de Gemini guardada en tu dispositivo.'),
                  ),
                );
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _quickAddDialog(
    BuildContext context,
    WidgetRef ref,
    FrequentFood food,
  ) async {
    final chosenType = await showModalBottomSheet<MealType>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Añadir "${food.name}"',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${food.defaultQuantity} • ${food.calories} kcal • ${food.proteinG.toStringAsFixed(1)}g proteína',
                style: const TextStyle(
                  color: AppColors.neonGreen,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 14),
              for (final type in MealType.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.add_circle_outline_rounded,
                    color: AppColors.neonGreen,
                  ),
                  title: Text(type.label),
                  onTap: () => Navigator.of(ctx).pop(type),
                ),
            ],
          ),
        ),
      ),
    );

    if (chosenType == null) return;
    await ref
        .read(nutritionControllerProvider)
        .quickAddFrequentFood(food: food, mealType: chosenType);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${food.name} añadido a ${chosenType.label}.')),
      );
    }
  }
}

class _MacroBarRow extends StatelessWidget {
  const _MacroBarRow({
    required this.label,
    required this.current,
    required this.goal,
    required this.unit,
    required this.color,
  });

  final String label;
  final double current;
  final double goal;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final progress = goal <= 0 ? 0.0 : (current / goal).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${current.toStringAsFixed(0)} / ${goal.toStringAsFixed(0)} $unit',
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: AppColors.surfaceVariant,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _FrequentFoodCard extends StatelessWidget {
  const _FrequentFoodCard({required this.food, required this.onTap});

  final FrequentFood food;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 168,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              food.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            Text(
              food.defaultQuantity,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${food.proteinG.toStringAsFixed(0)}g P',
                  style: const TextStyle(
                    color: AppColors.neonGreen,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                Text(
                  '${food.calories} kcal',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({required this.meal, required this.onDelete});

  final Meal meal;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = meal.photoPath != null && File(meal.photoPath!).existsSync();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (hasPhoto) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(meal.photoPath!),
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${meal.mealType.label} · ${AppDateUtils.formatTime(meal.loggedAt)}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${meal.totalCalories} kcal · P ${meal.totalProteinG.toStringAsFixed(1)}g · C ${meal.totalCarbsG.toStringAsFixed(1)}g · G ${meal.totalFatG.toStringAsFixed(1)}g',
                        style: const TextStyle(
                          color: AppColors.neonGreen,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Eliminar comida',
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                ),
              ],
            ),
            if (meal.items.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 8),
              for (final item in meal.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '• ${item.name} (${item.estimatedQuantity})',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      Text(
                        '${item.proteinG.toStringAsFixed(0)}g P · ${item.calories} kcal',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (meal.coachFeedback != null &&
                meal.coachFeedback!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Coach IA: ${meal.coachFeedback}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
