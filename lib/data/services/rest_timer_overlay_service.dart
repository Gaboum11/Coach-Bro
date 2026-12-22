import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class OverlayStopSnapshot {
  const OverlayStopSnapshot({
    required this.wasRunning,
    required this.remainingSeconds,
    required this.dismissed,
  });

  final bool wasRunning;
  final int remainingSeconds;
  final bool dismissed;
}

/// Puente nativo hacia `RestTimerOverlayService` en Android (`SYSTEM_ALERT_WINDOW`)
/// para que el temporizador de descanso flote sobre otras apps.
class RestTimerOverlayService {
  const RestTimerOverlayService._();

  static const MethodChannel _channel = MethodChannel(
    'com.gymrat.tracker/rest_overlay',
  );

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> hasPermission() async {
    if (!isSupported) return false;
    try {
      final res = await _channel.invokeMethod<bool>('hasPermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestPermission() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<bool>('requestPermission');
    } catch (_) {}
  }

  static Future<bool> startOverlay({
    required int remainingSeconds,
    String? exerciseLabel,
  }) async {
    if (!isSupported) return false;
    try {
      final res = await _channel.invokeMethod<bool>('startOverlay', {
        'remainingSeconds': remainingSeconds,
        'exerciseLabel': exerciseLabel ?? 'Descanso',
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<OverlayStopSnapshot?> stopOverlay() async {
    if (!isSupported) return null;
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>(
        'stopOverlay',
      );
      if (map == null) return null;
      return OverlayStopSnapshot(
        wasRunning: (map['wasRunning'] as bool?) ?? false,
        remainingSeconds: (map['remainingSeconds'] as num?)?.toInt() ?? 0,
        dismissed: (map['dismissed'] as bool?) ?? false,
      );
    } catch (_) {
      return null;
    }
  }
}
