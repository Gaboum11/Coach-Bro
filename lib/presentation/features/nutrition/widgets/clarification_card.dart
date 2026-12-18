import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../domain/models/coach_bro_models.dart';
import '../../../../domain/models/nutrition_models.dart';
import '../../../widgets/coach_bro_banner.dart';

/// Paso 2 (Human-in-the-Loop): Tarjeta interactiva donde Coach Bro hace las
/// preguntas de aclaración de Gemini con chips rápidos + campo de texto libre.
class ClarificationCard extends StatefulWidget {
  const ClarificationCard({
    super.key,
    required this.analysis,
    required this.selectedAnswers,
    required this.freeText,
    required this.isRefining,
    required this.onSelectQuickAnswer,
    required this.onFreeTextChanged,
    required this.onSubmitClarifications,
  });

  final AiNutritionAnalysis analysis;
  final Map<String, String> selectedAnswers;
  final String freeText;
  final bool isRefining;
  final void Function(String itemId, String answer) onSelectQuickAnswer;
  final ValueChanged<String> onFreeTextChanged;
  final VoidCallback onSubmitClarifications;

  @override
  State<ClarificationCard> createState() => _ClarificationCardState();
}

class _ClarificationCardState extends State<ClarificationCard> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.freeText);
  }

  @override
  void didUpdateWidget(covariant ClarificationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.freeText != widget.freeText &&
        _textController.text != widget.freeText) {
      _textController.text = widget.freeText;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final questions = widget.analysis.questions;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.athleticAmber.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.athleticAmber.withValues(alpha: 0.65),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CoachBroAvatar(
                mood: CoachBroMood.nutrition,
                size: 52,
                accentColor: AppColors.athleticAmber,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '¡Ojo, bro! Confírmame esto',
                      style: TextStyle(
                        color: AppColors.athleticAmber,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Respondeme rápido para clavarte los macros exactos de los ingredientes dudosos:',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final q in questions) ...[
            Text(
              q.question,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in q.quickOptions)
                  ChoiceChip(
                    label: Text(option),
                    selected: widget.selectedAnswers[q.itemId] == option,
                    selectedColor: AppColors.athleticAmber.withValues(
                      alpha: 0.28,
                    ),
                    onSelected: (_) =>
                        widget.onSelectQuickAnswer(q.itemId, option),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _textController,
            onChanged: widget.onFreeTextChanged,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Detalle adicional (opcional)',
              hintText:
                  'Ej: Es yuca cocida (~150g), el tocino fue en air fryer, son 200g de pechuga...',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.athleticAmber,
                foregroundColor: const Color(0xFF1A1000),
              ),
              onPressed:
                  widget.isRefining ? null : widget.onSubmitClarifications,
              icon: widget.isRefining
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF1A1000),
                      ),
                    )
                  : const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                widget.isRefining
                    ? 'Recalculando con Gemini...'
                    : 'Recalcular macros con mis respuestas',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
