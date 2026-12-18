import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import '../../core/theme/app_theme.dart';
import '../../data/services/app_update_service.dart';
import '../../domain/models/coach_bro_models.dart';
import 'coach_bro_banner.dart';
import 'gymbro_floating_modal.dart';

/// Modal flotante de GymBro que avisa cuando hay una nueva versión disponible
/// en GitHub Releases, descarga el APK con progreso en vivo y abre el instalador.
class GymBroUpdateModal extends StatefulWidget {
  const GymBroUpdateModal({
    super.key,
    required this.info,
    this.updateService,
  });

  final AppUpdateInfo info;
  final AppUpdateService? updateService;

  static Future<void> show(
    BuildContext context, {
    required AppUpdateInfo info,
    AppUpdateService? updateService,
  }) {
    return showGymBroFloatingModal<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => GymBroUpdateModal(
        info: info,
        updateService: updateService,
      ),
    );
  }

  @override
  State<GymBroUpdateModal> createState() => _GymBroUpdateModalState();
}

class _GymBroUpdateModalState extends State<GymBroUpdateModal> {
  late final AppUpdateService _service;
  bool _downloading = false;
  double _progress = 0.0;
  String? _downloadedPath;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _service = widget.updateService ?? AppUpdateService();
  }

  Future<void> _downloadAndInstall() async {
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _errorMessage = null;
      _progress = 0.0;
    });

    try {
      final path =
          _downloadedPath ??
          await _service.downloadApk(
            widget.info,
            onProgress: (p) {
              if (mounted) setState(() => _progress = p);
            },
          );
      if (!mounted) return;
      setState(() {
        _downloadedPath = path;
        _downloading = false;
      });

      final result = await _service.installApk(path);
      if (!mounted) return;
      if (result.type != ResultType.done) {
        setState(() {
          _errorMessage =
              'Activa "Instalar apps desconocidas" para GymRat Tracker y toca Instalar de nuevo.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _errorMessage = 'No se pudo descargar la actualización: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final pct = (_progress * 100).round();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GymBroStage(
          size: 112,
          child: CoachBroAvatar(
            mood: CoachBroMood.celebrate,
            size: 104,
            frameless: true,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '¡Nueva versión v${info.latestVersion}!',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Tienes v${info.currentVersion}'
          '${info.formattedSize.isNotEmpty ? ' · ${info.formattedSize}' : ''}',
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),

        // Notas de la versión
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxHeight: 150),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F8FA),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: SingleChildScrollView(
            child: Text(
              info.releaseNotes,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ),
        ),

        if (_downloading) ...[
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _progress > 0 ? _progress : null,
              minHeight: 7,
              backgroundColor: AppColors.surfaceVariant,
              color: const Color(0xFF1E2226),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _progress > 0
                ? 'Descargando actualización... $pct%'
                : 'Conectando con GitHub Releases...',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        if (_errorMessage != null) ...[
          const SizedBox(height: 10),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFC62828),
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],

        const SizedBox(height: 18),

        GymBroModalPrimaryButton(
          label: _downloading
              ? 'Descargando $pct%...'
              : (_downloadedPath != null
                  ? 'Instalar v${info.latestVersion}'
                  : 'Actualizar ahora'),
          onPressed: _downloadAndInstall,
        ),
        const SizedBox(height: 6),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textMuted,
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          onPressed: _downloading ? null : () => Navigator.of(context).pop(),
          child: const Text('Más tarde'),
        ),
      ],
    );
  }
}
