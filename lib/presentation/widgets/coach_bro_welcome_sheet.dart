import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import 'coach_bro_banner.dart';

/// Recorrido interactivo estilo Duolingo donde GymBro se presenta y guía
/// al usuario por la app: rutina offline con demos, variantes y nutrición IA.
class CoachBroWelcomeSheet extends StatefulWidget {
  const CoachBroWelcomeSheet({super.key});

  @override
  State<CoachBroWelcomeSheet> createState() => _CoachBroWelcomeSheetState();
}

class _CoachBroWelcomeSheetState extends State<CoachBroWelcomeSheet> {
  int _step = 0;

  static const _slides = [
    (
      mood: CoachBroMood.greeting,
      badge: 'PASO 1 DE 4',
      title: '¡Hola! Soy GymBro',
      body:
          'Tu compañero de recomposición corporal. Te saludo, te acompaño en cada pantalla y puedes tocarme en cualquier momento para hacer check-in o pedir tips.',
      cta: 'Siguiente',
    ),
    (
      mood: CoachBroMood.whistle,
      badge: 'PASO 2 DE 4',
      title: 'Entreno 100% Offline + Variantes',
      body:
          'Tu rutina de 5 días ya viene lista con mis dibujos haciendo cada ejercicio. Si una máquina está ocupada, toca "Cambiar a Variante" y sigo llevando tus marcas y descansos.',
      cta: 'Siguiente',
    ),
    (
      mood: CoachBroMood.nutrition,
      badge: 'PASO 3 DE 4',
      title: 'Escáner de Comidas con IA',
      body:
          'Toma foto o escribe tu plato: desgloso cada ingrediente y te pregunto si hay algo dudoso para clavar tus 180g diarios de proteína.',
      cta: 'Siguiente',
    ),
    (
      mood: CoachBroMood.celebrate,
      badge: 'PASO 4 DE 4',
      title: '¡Listos para romper marcas!',
      body:
          'Usa el botón negro "+" abajo para registrar entreno, comida o pasos al instante. ¡A darle con todo, bro!',
      cta: '¡Empezar con GymBro!',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_step];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 16),

            // Globo de diálogo estilo Duolingo encima de GymBro
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border, width: 1.4),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Column(
                  key: ValueKey(_step),
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.neonGreen,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        slide.badge,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      slide.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      slide.body,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),
            CoachBroAvatar(
              mood: slide.mood,
              size: 152,
              frameless: true,
            ),
            const SizedBox(height: 14),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _step ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _step ? AppColors.ink : AppColors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (_step < _slides.length - 1) {
                    setState(() => _step++);
                  } else {
                    Navigator.of(context).pop();
                  }
                },
                child: Text(slide.cta),
              ),
            ),
            if (_step < _slides.length - 1) ...[
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Saltar recorrido'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
