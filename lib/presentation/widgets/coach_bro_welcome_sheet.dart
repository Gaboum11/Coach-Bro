import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import 'coach_bro_banner.dart';

/// Recorrido interactivo estilo Duolingo donde Coach Bro se presenta y explica
/// cómo acompañará al usuario en entreno, variantes y nutrición IA.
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
      badge: 'PASO 1 DE 3',
      title: '¡Qué onda! Soy Coach Bro',
      body:
          'Voy a acompañarte en cada pantalla de tu recomposición corporal. Tócame en cualquier momento si quieres un tip de técnica, proteína o motivación.',
      cta: 'Siguiente',
    ),
    (
      mood: CoachBroMood.whistle,
      badge: 'PASO 2 DE 3',
      title: 'Entreno 100% Offline + Variantes',
      body:
          'Tu rutina de 5 días ya está cargada. Si una máquina está ocupada en el gym, toca "Cambiar a Variante" y yo guardo exactamente qué hiciste y activo tu cronómetro.',
      cta: 'Siguiente',
    ),
    (
      mood: CoachBroMood.nutrition,
      badge: 'PASO 3 DE 3',
      title: 'Escáner de Comidas con IA',
      body:
          'Sube foto o texto de tu plato: desgloso cada ingrediente y te pregunto si algo es dudoso para clavar tus 180g diarios de proteína.',
      cta: '¡A darle, Coach Bro!',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_step];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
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
            const SizedBox(height: 18),
            CoachBroAvatar(
              mood: slide.mood,
              size: 112,
              accentColor: _step == 1
                  ? AppColors.athleticAmber
                  : _step == 2
                      ? AppColors.electricCyan
                      : AppColors.neonGreen,
            ),
            const SizedBox(height: 14),
            Text(
              slide.badge,
              style: const TextStyle(
                color: AppColors.neonGreen,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.9,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              slide.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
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
            const SizedBox(height: 18),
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
                      color: i == _step
                          ? AppColors.neonGreen
                          : AppColors.surfaceHighlight,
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
          ],
        ),
      ),
    );
  }
}
