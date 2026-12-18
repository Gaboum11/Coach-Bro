import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/coach_bro_models.dart';
import 'coach_bro_banner.dart';

/// Una línea de diálogo dentro de una escena tipo videojuego RPG con GymBro.
class GymBroStoryLine {
  const GymBroStoryLine({
    required this.mood,
    required this.text,
    this.speakerTag = 'GYMBRO · TU COACH',
    this.missionBadge,
    this.primaryActionLabel,
    this.onPrimaryAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  final CoachBroMood mood;
  final String text;
  final String speakerTag;
  final String? missionBadge;
  final String? primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
}

/// Escena interactiva estilo videojuego RPG / novela visual:
/// oscurece y difumina el fondo, GymBro se interpone con animación juguetona
/// sobre un cuadro de diálogo caricaturesco con texto máquina de escribir y
/// flecha rebotando para contarte tu historia o misión del día.
class GymBroStoryCutscene extends StatefulWidget {
  const GymBroStoryCutscene({
    super.key,
    required this.lines,
    this.onFinished,
  });

  final List<GymBroStoryLine> lines;
  final VoidCallback? onFinished;

  static Future<void> show(
    BuildContext context, {
    required List<GymBroStoryLine> lines,
    bool barrierDismissible = true,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: 'Cerrar diálogo de GymBro',
      barrierColor: Colors.black.withValues(alpha: 0.48),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (dialogContext, _, _) {
        return GymBroStoryCutscene(
          lines: lines,
          onFinished: () => Navigator.of(dialogContext).pop(),
        );
      },
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 8 * curved.value,
            sigmaY: 8 * curved.value,
          ),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }

  @override
  State<GymBroStoryCutscene> createState() => _GymBroStoryCutsceneState();
}

class _GymBroStoryCutsceneState extends State<GymBroStoryCutscene>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  int _visibleChars = 0;
  Timer? _typeTimer;
  late final AnimationController _floatController;

  GymBroStoryLine get _currentLine =>
      widget.lines[_index.clamp(0, widget.lines.length - 1)];

  bool get _isLineComplete => _visibleChars >= _currentLine.text.length;
  bool get _isLastLine => _index >= widget.lines.length - 1;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _startTypingCurrentLine();
  }

  @override
  void dispose() {
    _typeTimer?.cancel();
    _floatController.dispose();
    super.dispose();
  }

  void _startTypingCurrentLine() {
    _typeTimer?.cancel();
    _visibleChars = 0;
    final fullLength = _currentLine.text.length;
    _typeTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_visibleChars >= fullLength) {
        timer.cancel();
        return;
      }
      setState(() {
        _visibleChars = (_visibleChars + 2).clamp(0, fullLength);
      });
    });
  }

  void _handleTapDialogue() {
    HapticFeedback.selectionClick();
    if (!_isLineComplete) {
      _typeTimer?.cancel();
      setState(() => _visibleChars = _currentLine.text.length);
      return;
    }
    if (!_isLastLine) {
      setState(() => _index++);
      _startTypingCurrentLine();
    } else if (_currentLine.primaryActionLabel == null) {
      widget.onFinished?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final line = _currentLine;
    final shownText = line.text.substring(
      0,
      _visibleChars.clamp(0, line.text.length),
    );

    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Stack(
          children: [
            // Toque en el fondo avanza o completa el texto
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _handleTapDialogue,
                child: const SizedBox.expand(),
              ),
            ),

            // Botón saltar arriba a la derecha
            Positioned(
              top: 10,
              right: 16,
              child: TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.45),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                onPressed: () => widget.onFinished?.call(),
                child: const Text(
                  'Saltar',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),

            // Escena inferior: GymBro flotando encima de su caja de diálogo RPG
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Badge de misión arriba del personaje si existe
                      if (line.missionBadge != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFA3E635),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: const Color(0xFF1E2226),
                              width: 2.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            line.missionBadge!.toUpperCase(),
                            style: const TextStyle(
                              color: Color(0xFF1E2226),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // Avatar GymBro grande con animación suave de respiración/salto
                      AnimatedBuilder(
                        animation: _floatController,
                        builder: (context, child) {
                          final dy = -7.0 * Curves.easeInOut.transform(
                            _floatController.value,
                          );
                          return Transform.translate(
                            offset: Offset(0, dy),
                            child: child,
                          );
                        },
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Container(
                            key: ValueKey('${line.mood.name}_$_index'),
                            width: 176,
                            height: 176,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFFD9F99D).withValues(alpha: 0.5),
                                  const Color(0xFFD9F99D).withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                            child: Center(
                              child: CoachBroAvatar(
                                mood: line.mood,
                                size: 162,
                                frameless: true,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Caja de diálogo estilo videojuego RPG
                      GestureDetector(
                        onTap: _handleTapDialogue,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(20, 26, 20, 18),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: const Color(0xFF1E2226),
                                  width: 3,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0xFF1E2226),
                                    offset: Offset(0, 6),
                                    blurRadius: 0,
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: 74,
                                    ),
                                    child: Text(
                                      shownText,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        height: 1.45,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  // Botones de acción en el último diálogo o indicador ▼
                                  if (_isLineComplete &&
                                      line.primaryActionLabel != null) ...[
                                    Row(
                                      children: [
                                        if (line.secondaryActionLabel != null) ...[
                                          Expanded(
                                            child: OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    const Color(0xFF1E2226),
                                                side: const BorderSide(
                                                  color: Color(0xFF1E2226),
                                                  width: 2,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 12,
                                                    ),
                                              ),
                                              onPressed: () {
                                                widget.onFinished?.call();
                                                line.onSecondaryAction?.call();
                                              },
                                              child: Text(
                                                line.secondaryActionLabel!,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        Expanded(
                                          child: FilledButton(
                                            style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  const Color(0xFF1E2226),
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 12,
                                                  ),
                                            ),
                                            onPressed: () {
                                              widget.onFinished?.call();
                                              line.onPrimaryAction?.call();
                                            },
                                            child: Text(
                                              line.primaryActionLabel!,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ] else ...[
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${_index + 1} / ${widget.lines.length}',
                                          style: const TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        AnimatedOpacity(
                                          opacity: _isLineComplete ? 1.0 : 0.35,
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                _isLastLine
                                                    ? 'Toca para cerrar'
                                                    : 'Toca para seguir',
                                                style: const TextStyle(
                                                  color: AppColors.textSecondary,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons.arrow_drop_down_circle_rounded,
                                                size: 18,
                                                color: Color(0xFF1E2226),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            // Etiqueta del personaje (Nameplate caricaturesco)
                            Positioned(
                              top: -15,
                              left: 18,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E2226),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFA3E635),
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  line.speakerTag,
                                  style: const TextStyle(
                                    color: Color(0xFFA3E635),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
