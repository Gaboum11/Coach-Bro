import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import 'coach_bro_banner.dart';
import 'gymbro_floating_modal.dart';

/// Recorrido interactivo donde GymBro presenta toda la app dentro de una
/// tarjeta flotante limpia con fondo difuminado.
class CoachBroWelcomeSheet extends StatefulWidget {
  const CoachBroWelcomeSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showGymBroFloatingModal<void>(
      context: context,
      builder: (_) => const CoachBroWelcomeSheet(),
    );
  }

  @override
  State<CoachBroWelcomeSheet> createState() => _CoachBroWelcomeSheetState();
}

class _CoachBroWelcomeSheetState extends State<CoachBroWelcomeSheet> {
  int _step = 0;

  static const _slides = [
    (
      mood: CoachBroMood.greeting,
      title: '¡Hola! Soy GymBro',
      body:
          'Voy a acompañarte en tu recomposición corporal. Tócame cuando quieras hacer check-in, ajustar tu sesión o pedir un consejo rápido.',
      cta: 'Continuar',
    ),
    (
      mood: CoachBroMood.whistle,
      title: 'Entreno 100% Offline + Variantes',
      body:
          'Tu plan de 5 días ya está cargado con referencias visuales. Si una máquina está ocupada, cambia a una variante y guardo tu progreso igual.',
      cta: 'Siguiente',
    ),
    (
      mood: CoachBroMood.nutrition,
      title: 'Nutrición clara, sin fricción',
      body:
          'Registra tus platos por foto o texto, aclara ingredientes dudosos en un toque y vigila tus 180g de proteína diarios.',
      cta: 'Siguiente',
    ),
    (
      mood: CoachBroMood.celebrate,
      title: '¡Listos para romper marcas!',
      body:
          'Usa el botón "+" en la barra inferior para iniciar tu entreno, registrar una comida o sumar pasos al instante.',
      cta: '¡Empezar con GymBro!',
    ),
  ];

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
        const SizedBox(height: 18),

        // GymBro original flotando con halo suave
        GymBroStage(
          size: 164,
          child: CoachBroAvatar(
            mood: slide.mood,
            size: 152,
            frameless: true,
          ),
        ),
        const SizedBox(height: 14),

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
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                slide.body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14.5,
                  height: 1.48,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        GymBroModalPrimaryButton(
          label: slide.cta,
          onPressed: () {
            if (_step < _slides.length - 1) {
              setState(() => _step++);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        if (_step < _slides.length - 1) ...[
          const SizedBox(height: 8),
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
