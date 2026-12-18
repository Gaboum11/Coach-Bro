import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import 'coach_bro_banner.dart';
import 'gymbro_floating_modal.dart';

/// Recorrido interactivo donde GymBro se interpone al inicio de la app
/// con fondo difuminado, te guía paso a paso y te permite sincronizar qué día
/// de tu rutina haces hoy (Día 1..5).
class CoachBroWelcomeSheet extends StatefulWidget {
  const CoachBroWelcomeSheet({
    super.key,
    this.initialDayNumber = 1,
    this.onSyncDay,
  });

  final int initialDayNumber;
  final ValueChanged<int>? onSyncDay;

  static Future<void> show(
    BuildContext context, {
    int initialDayNumber = 1,
    ValueChanged<int>? onSyncDay,
    bool barrierDismissible = true,
  }) {
    return showGymBroFloatingModal<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (_) => CoachBroWelcomeSheet(
        initialDayNumber: initialDayNumber,
        onSyncDay: onSyncDay,
      ),
    );
  }

  @override
  State<CoachBroWelcomeSheet> createState() => _CoachBroWelcomeSheetState();
}

class _CoachBroWelcomeSheetState extends State<CoachBroWelcomeSheet> {
  int _step = 0;
  late int _selectedDay;

  static const _dayShortNames = [
    (num: 1, label: 'Día 1 · Pecho y Tríceps'),
    (num: 2, label: 'Día 2 · Espalda y Bíceps'),
    (num: 3, label: 'Día 3 · Pierna Completa'),
    (num: 4, label: 'Día 4 · Hombros y Core'),
    (num: 5, label: 'Día 5 · Upper/Lower'),
  ];

  static const _slides = [
    (
      mood: CoachBroMood.greeting,
      title: '¡Hola! Soy GymBro',
      body:
          'Antes de empezar, déjame darte un recorrido rápido. Voy a acompañarte en tus entrenos, variantes y proteína diaria.',
      cta: 'Continuar',
    ),
    (
      mood: CoachBroMood.whistle,
      title: '¿Qué día haces hoy?',
      body:
          'Sincroniza tu rutina ahora (por ejemplo Día 4) para que Hoy y tus siguientes días sigan tu ciclo exacto.',
      cta: 'Siguiente',
    ),
    (
      mood: CoachBroMood.nutrition,
      title: 'Nutrición clara, sin fricción',
      body:
          'Escanea tus platos con foto o texto para calcular calorías y llegar a tus 180g diarios de proteína.',
      cta: 'Siguiente',
    ),
    (
      mood: CoachBroMood.celebrate,
      title: '¡Listos para romper marcas!',
      body:
          'Tócame cuando quieras hacer check-in o usa el botón "+" abajo para registrar entreno, comida o pasos al instante.',
      cta: '¡Empezar con GymBro!',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedDay = widget.initialDayNumber.clamp(1, 5);
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_step];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Indicador minimalista de pasos arriba
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _slides.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3.5),
                width: i == _step ? 22 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == _step
                      ? const Color(0xFF1E2226)
                      : AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // GymBro original flotando con halo suave
        GymBroStage(
          size: _step == 1 ? 124 : 156,
          child: CoachBroAvatar(
            mood: slide.mood,
            size: _step == 1 ? 116 : 146,
            frameless: true,
          ),
        ),
        const SizedBox(height: 12),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Column(
            key: ValueKey(_step),
            children: [
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                slide.body,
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

        // En el Paso 2, selector interactivo para sincronizar el día de hoy
        if (_step == 1) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            alignment: WrapAlignment.center,
            children: [
              for (final item in _dayShortNames)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedDay = item.num);
                    widget.onSyncDay?.call(item.num);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _selectedDay == item.num
                          ? const Color(0xFF1E2226)
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(
                      item.label,
                      style: TextStyle(
                        color: _selectedDay == item.num
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],

        const SizedBox(height: 22),

        GymBroModalPrimaryButton(
          label: slide.cta,
          onPressed: () {
            if (_step == 1) {
              widget.onSyncDay?.call(_selectedDay);
            }
            if (_step < _slides.length - 1) {
              setState(() => _step++);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        if (_step < _slides.length - 1) ...[
          const SizedBox(height: 6),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textMuted,
              textStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Omitir recorrido'),
          ),
        ],
      ],
    );
  }
}
