import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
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
    final accent =
        timer.justFinished ? AppColors.athleticAmber : AppColors.neonGreen;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceHighlight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.7), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 16,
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
                accentColor: accent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      timer.justFinished
                          ? '¡PEEP! ¡A darle a la siguiente serie!'
                          : 'Coach Bro: Respira y recupera',
                      style: TextStyle(
                        color: accent,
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
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                AppDateUtils.formatDuration(timer.remainingSeconds),
                style: TextStyle(
                  color: accent,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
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
                  color: AppColors.textPrimary,
                ),
              ),
              IconButton(
                tooltip: 'Cerrar temporizador',
                onPressed: notifier.dismiss,
                icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: timer.justFinished ? 1.0 : timer.progress,
              minHeight: 5,
              backgroundColor: AppColors.surface,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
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
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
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
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.neonGreen.withValues(alpha: 0.2)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.neonGreen : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.neonGreen : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
