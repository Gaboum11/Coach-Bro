import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Anillo visual de progreso de proteína diaria (ej: 72g / 180g).
class MacroProgressRing extends StatelessWidget {
  const MacroProgressRing({
    super.key,
    required this.consumedProteinG,
    required this.goalProteinG,
    this.size = 112,
  });

  final double consumedProteinG;
  final double goalProteinG;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ratio = goalProteinG <= 0
        ? 0.0
        : (consumedProteinG / goalProteinG).clamp(0.0, 1.0);
    final reached = consumedProteinG >= goalProteinG && goalProteinG > 0;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: ratio,
          trackColor: AppColors.surfaceHighlight,
          progressColor: reached ? AppColors.neonGreen : AppColors.athleticAmber,
          strokeWidth: 7.5,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${consumedProteinG.toStringAsFixed(0)}g',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '/ ${goalProteinG.toStringAsFixed(0)}g',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'PROTEÍNA',
                style: TextStyle(
                  color: reached ? AppColors.neonGreen : AppColors.athleticAmber,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor;
  }
}
