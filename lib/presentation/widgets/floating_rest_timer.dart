import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../data/services/rest_timer_overlay_service.dart';
import '../../domain/models/coach_bro_models.dart';
import '../providers/workout_providers.dart';
import 'coach_bro_banner.dart';

/// Cronómetro flotante configurable (60s, 90s, 120s) con Coach Bro animándote
/// y tocando el silbato al terminar el descanso.
class FloatingRestTimer extends ConsumerWidget {
  const FloatingRestTimer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(restTimerProvider);
    if (!timer.isActive) return const SizedBox.shrink();

    final notifier = ref.read(restTimerProvider.notifier);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceHighlight,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              CoachBroAvatar(
                mood: timer.justFinished
                    ? CoachBroMood.whistle
                    : CoachBroMood.thumbsUp,
                size: 46,
                accentColor: Colors.white,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      timer.justFinished
                          ? '¡PEEP! ¡A darle a la siguiente serie!'
                          : 'GymBro: Respira y recupera',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (timer.exerciseLabel != null)
                      Text(
                        timer.exerciseLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.onDarkSecondary,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                AppDateUtils.formatDuration(timer.remainingSeconds),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: timer.isPaused ? 'Reanudar' : 'Pausar',
                onPressed: timer.justFinished ? null : notifier.togglePause,
                icon: Icon(
                  timer.isPaused
                      ? Icons.play_arrow_rounded
                      : Icons.pause_rounded,
                  color: Colors.white,
                ),
              ),
              IconButton(
                tooltip: 'Cerrar temporizador',
                onPressed: notifier.dismiss,
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.onDarkSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: timer.justFinished ? 1.0 : timer.progress,
              minHeight: 4,
              backgroundColor: Colors.white.withValues(alpha: 0.16),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final preset in AppConstants.restTimerPresets) ...[
                _PresetPill(
                  label: '${preset}s',
                  selected: timer.preferredDuration == preset,
                  onTap: () => notifier.setPreferredDuration(preset),
                ),
                const SizedBox(width: 6),
              ],
              const Spacer(),
              if (RestTimerOverlayService.isSupported)
                IconButton(
                  tooltip: 'Superponer sobre otras apps',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    final hasPerm =
                        await RestTimerOverlayService.hasPermission();
                    if (!hasPerm) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Activa "Mostrar sobre otras apps" para GymRat Tracker y el timer flotará siempre al salir.',
                            ),
                          ),
                        );
                      }
                      await RestTimerOverlayService.requestPermission();
                      return;
                    }
                    await RestTimerOverlayService.startOverlay(
                      remainingSeconds: timer.remainingSeconds,
                      exerciseLabel: timer.exerciseLabel,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Temporizador flotante activo sobre otras apps.',
                          ),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  icon: const Icon(
                    Icons.picture_in_picture_alt_rounded,
                    color: AppColors.neonGreenBright,
                    size: 19,
                  ),
                ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => notifier.addSeconds(15),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('+15s'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PresetPill extends StatelessWidget {
  const _PresetPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.ink : Colors.white,
          ),
        ),
      ),
    );
  }
}
