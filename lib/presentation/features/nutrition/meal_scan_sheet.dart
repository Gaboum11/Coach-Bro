import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/nutrition_models.dart';
import '../../providers/nutrition_providers.dart';
import 'widgets/clarification_card.dart';
import 'widgets/editable_meal_item_tile.dart';

/// Flujo completo de registro de comida con IA multimodal (Human-in-the-Loop):
/// Paso 1: Cámara / Galería / Texto -> Gemini JSON estructurado.
/// Paso 2: Preguntas de aclaración interactivas + recálculo.
/// Paso 3: Desglose editable por ingrediente y guardado granular en SQLite.
class MealScanScreen extends ConsumerStatefulWidget {
  const MealScanScreen({super.key, this.initialMealType});

  final MealType? initialMealType;

  @override
  ConsumerState<MealScanScreen> createState() => _MealScanScreenState();
}

class _MealScanScreenState extends ConsumerState<MealScanScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _contextCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(mealScanProvider.notifier)
          .reset(defaultMealType: widget.initialMealType);
    });
  }

  @override
  void dispose() {
    _contextCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
      );
      if (file == null) return;
      await ref.read(mealScanProvider.notifier).setImageFromFilePath(file.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo abrir la cámara/galería: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mealScanProvider);
    final notifier = ref.read(mealScanProvider.notifier);
    final frequentAsync = ref.watch(frequentFoodsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Escanear Comida IA'),
        actions: [
          if (state.step == MealScanStep.reviewing)
            TextButton(
              onPressed: () => notifier.reset(defaultMealType: state.mealType),
              child: const Text('Nueva foto'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          // Selector de tipo de comida
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in MealType.values)
                ChoiceChip(
                  label: Text(type.label),
                  selected: state.mealType == type,
                  onSelected: (_) => notifier.setMealType(type),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Vista previa de imagen o botones Cámara / Galería
          if (state.imagePath != null)
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.file(
                    File(state.imagePath!),
                    width: double.infinity,
                    height: 210,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.65),
                    ),
                    onPressed: notifier.clearImage,
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ),
              ],
            )
          else
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.camera_alt_rounded,
                    size: 40,
                    color: AppColors.neonGreen,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Fotografía tu plato o descríbelo',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Gemini desglosará cada ingrediente y te preguntará si algo es ambiguo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_rounded),
                          label: const Text('Cámara'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_rounded),
                          label: const Text('Galería'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          const SizedBox(height: 14),

          // Contexto opcional antes de enviar a Gemini
          if (state.step == MealScanStep.capture) ...[
            TextField(
              controller: _contextCtrl,
              maxLines: 3,
              onChanged: notifier.setInitialTextContext,
              decoration: const InputDecoration(
                labelText: 'Contexto de texto (opcional o sin foto)',
                hintText:
                    'Ej: 200g pechuga a la plancha, 150g arroz blanco y aguacate. O añade detalles de cocción...',
              ),
            ),
            const SizedBox(height: 14),

            if (state.errorMessage != null) ...[
              _ErrorBanner(
                message: state.errorMessage!,
                showOfflineFallback: state.isOfflineError,
                onOfflineFallback: notifier.enterManualOfflineMode,
              ),
              const SizedBox(height: 12),
            ],

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: state.isAnalyzing ? null : notifier.analyzeWithGemini,
                icon: state.isAnalyzing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Color(0xFF0A0D00),
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded),
                label: Text(
                  state.isAnalyzing
                      ? 'Analizando ingredientes con Gemini...'
                      : 'Analizar con IA Multimodal',
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: notifier.enterManualOfflineMode,
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Registrar manualmente (Offline)'),
              ),
            ),
          ],

          // PASO 2 y PASO 3: Revisión, Aclaración Interactiva y Guardado Granular
          if (state.step == MealScanStep.reviewing) ...[
            if (state.errorMessage != null) ...[
              _ErrorBanner(
                message: state.errorMessage!,
                showOfflineFallback: false,
              ),
              const SizedBox(height: 12),
            ],

            // Paso 2: Tarjeta interactiva de aclaración si Gemini detectó ambigüedades
            if (state.analysis != null &&
                state.analysis!.shouldShowClarificationCard) ...[
              ClarificationCard(
                analysis: state.analysis!,
                selectedAnswers: state.selectedAnswers,
                freeText: state.freeTextClarification,
                isRefining: state.isRefining,
                onSelectQuickAnswer: notifier.selectQuickAnswer,
                onFreeTextChanged: notifier.setFreeTextClarification,
                onSubmitClarifications: notifier.submitClarifications,
              ),
              const SizedBox(height: 16),
            ],

            // Feedback del Coach
            if (state.coachFeedback.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.neonGreen.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.neonGreen.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.psychology_rounded,
                      color: AppColors.neonGreen,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Feedback del Coach',
                            style: TextStyle(
                              color: AppColors.neonGreen,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            state.coachFeedback,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Resumen acumulado de macros del plato
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _TotalStat(
                    label: 'Calorías',
                    value: '${state.totalCalories}',
                    unit: 'kcal',
                    color: AppColors.textPrimary,
                  ),
                  _TotalStat(
                    label: 'Proteína',
                    value: state.totalProteinG.toStringAsFixed(1),
                    unit: 'g',
                    color: AppColors.neonGreen,
                  ),
                  _TotalStat(
                    label: 'Carbs',
                    value: state.totalCarbsG.toStringAsFixed(1),
                    unit: 'g',
                    color: AppColors.electricCyan,
                  ),
                  _TotalStat(
                    label: 'Grasas',
                    value: state.totalFatG.toStringAsFixed(1),
                    unit: 'g',
                    color: AppColors.athleticAmber,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ingredientes detectados',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _openAddManualItemDialog(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Añadir manual'),
                ),
              ],
            ),

            if (state.editableItems.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'Aún no hay ingredientes. Agrega uno manual o toca un alimento frecuente abajo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              for (var i = 0; i < state.editableItems.length; i++)
                EditableMealItemTile(
                  item: state.editableItems[i],
                  onUpdated: (updated) =>
                      notifier.updateEditableItem(i, updated),
                  onRemoved: () => notifier.removeEditableItem(i),
                ),

            // Alimentos Frecuentes para añadir en 1 toque sin gastar API
            frequentAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (foods) {
                if (foods.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    const Text(
                      'Añadir desde Alimentos Frecuentes (1 toque)',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final food in foods.take(8))
                          ActionChip(
                            avatar: const Icon(
                              Icons.add_circle_outline_rounded,
                              size: 16,
                              color: AppColors.neonGreen,
                            ),
                            label: Text(
                              '${food.name} (${food.proteinG.toStringAsFixed(0)}g P)',
                            ),
                            onPressed: () =>
                                notifier.addEditableItem(food.toMealItem()),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: state.isSaving
                    ? null
                    : () async {
                        final saved = await notifier.saveConfirmedMeal();
                        if (saved && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Comida e ingredientes guardados en SQLite.',
                              ),
                            ),
                          );
                          Navigator.of(context).pop();
                        }
                      },
                icon: state.isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_rounded),
                label: Text(
                  state.isSaving
                      ? 'Guardando...'
                      : 'Guardar Comida (${state.totalProteinG.toStringAsFixed(0)}g Proteína)',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openAddManualItemDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '150 g');
    final calCtrl = TextEditingController();
    final protCtrl = TextEditingController();
    final carbCtrl = TextEditingController(text: '0');
    final fatCtrl = TextEditingController(text: '0');

    final item = await showDialog<MealItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Nuevo ingrediente'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Alimento',
                  hintText: 'Ej: Pechuga de pollo a la plancha',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                decoration: const InputDecoration(
                  labelText: 'Cantidad',
                  hintText: 'Ej: 200 g',
                ),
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
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final qty = qtyCtrl.text.trim().isEmpty
                  ? '1 porción'
                  : qtyCtrl.text.trim();
              Navigator.of(ctx).pop(
                MealItem(
                  name: name,
                  estimatedQuantity: qty,
                  grams: MealItem.parseGramsFromText(qty),
                  confidence: 'confirmada',
                  calories: int.tryParse(calCtrl.text) ?? 0,
                  proteinG: double.tryParse(protCtrl.text) ?? 0,
                  carbsG: double.tryParse(carbCtrl.text) ?? 0,
                  fatG: double.tryParse(fatCtrl.text) ?? 0,
                ),
              );
            },
            child: const Text('Añadir'),
          ),
        ],
      ),
    );

    if (item != null) {
      ref.read(mealScanProvider.notifier).addEditableItem(item);
    }
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.showOfflineFallback,
    this.onOfflineFallback,
  });

  final String message;
  final bool showOfflineFallback;
  final VoidCallback? onOfflineFallback;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.coralRed.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.coralRed.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                color: AppColors.coralRed,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          if (showOfflineFallback && onOfflineFallback != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onOfflineFallback,
              child: const Text('Continuar en modo manual offline'),
            ),
          ],
        ],
      ),
    );
  }
}

class _TotalStat extends StatelessWidget {
  const _TotalStat({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  final String label;
  final String value;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 2),
        Text(
          '$value $unit',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}
