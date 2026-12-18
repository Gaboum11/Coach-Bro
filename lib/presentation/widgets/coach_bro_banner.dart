import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';

/// Avatar animado de Coach Bro con efecto de rebote suave y respuesta al toque.
class CoachBroAvatar extends StatefulWidget {
  const CoachBroAvatar({
    super.key,
    required this.mood,
    this.size = 78,
    this.accentColor = AppColors.ink,
    this.onTap,
    this.animate = true,
    this.frameless = false,
  });

  final CoachBroMood mood;
  final double size;
  final Color accentColor;
  final VoidCallback? onTap;
  final bool animate;
  final bool frameless;

  @override
  State<CoachBroAvatar> createState() => _CoachBroAvatarState();
}

class _CoachBroAvatarState extends State<CoachBroAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.12)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.12, end: 1.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 55,
      ),
    ]).animate(_bounceCtrl);
  }

  @override
  void didUpdateWidget(covariant CoachBroAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood && widget.animate) {
      _bounceCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.animate) {
      _bounceCtrl.forward(from: 0);
    }
    HapticFeedback.selectionClick();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final image = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: Image.asset(
        widget.mood.assetPath,
        key: ValueKey(widget.mood),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(
          Icons.fitness_center_rounded,
          color: AppColors.ink,
          size: widget.size * 0.45,
        ),
      ),
    );

    return GestureDetector(
      onTap: widget.onTap != null ? _handleTap : null,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: widget.frameless
            ? SizedBox(
                width: widget.size,
                height: widget.size,
                child: image,
              )
            : Container(
                width: widget.size,
                height: widget.size,
                padding: EdgeInsets.all(widget.size * 0.05),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.accentColor,
                    width: 2.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.09),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipOval(child: image),
              ),
      ),
    );
  }
}

/// Banner interactivo estilo Duolingo: GymBro + globo de diálogo contextual.
/// Al tocarlo rebota y abre interacción / tips del coach.
class CoachBroBanner extends StatelessWidget {
  const CoachBroBanner({
    super.key,
    required this.coachMessage,
    this.onPoke,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final CoachBroMessage coachMessage;
  final VoidCallback? onPoke;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  Color get _accent => coachMessage.isHighlight
      ? AppColors.ink
      : AppColors.border;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final avatarSize = compact
            ? 64.0
            : (constraints.maxWidth < 360 ? 72.0 : 84.0);

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CoachBroAvatar(
              mood: coachMessage.mood,
              size: avatarSize,
              accentColor: _accent,
              onTap: onPoke,
            ),
            const SizedBox(width: 8),
            // Punta del globo de diálogo apuntando a GymBro
            CustomPaint(
              size: const Size(8, 14),
              painter: _SpeechTailPainter(
                fillColor: AppColors.surface,
                borderColor: coachMessage.isHighlight
                    ? AppColors.ink
                    : AppColors.border,
              ),
            ),
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onPoke,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: EdgeInsets.all(compact ? 12 : 14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: coachMessage.isHighlight
                            ? AppColors.ink
                            : AppColors.border,
                        width: coachMessage.isHighlight ? 1.4 : 1,
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Column(
                        key: ValueKey(
                          '${coachMessage.badge}_${coachMessage.message}',
                        ),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: coachMessage.isHighlight
                                      ? AppColors.ink
                                      : AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  coachMessage.badge,
                                  style: TextStyle(
                                    color: coachMessage.isHighlight
                                        ? Colors.white
                                        : AppColors.ink,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (onPoke != null)
                                const Icon(
                                  Icons.touch_app_rounded,
                                  size: 14,
                                  color: AppColors.textMuted,
                                ),
                            ],
                          ),
                          if (coachMessage.title != null) ...[
                            const SizedBox(height: 5),
                            Text(
                              coachMessage.title!,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            coachMessage.message,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              height: 1.38,
                            ),
                          ),
                          if (actionLabel != null && onAction != null) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                ),
                                onPressed: onAction,
                                child: Text(
                                  actionLabel!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SpeechTailPainter extends CustomPainter {
  _SpeechTailPainter({
    required this.fillColor,
    required this.borderColor,
  });

  final Color fillColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height)
      ..close();

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawPath(path, fillPaint);
    canvas.drawLine(
      Offset(size.width, 0),
      Offset(0, size.height / 2),
      borderPaint,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeechTailPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor;
}
