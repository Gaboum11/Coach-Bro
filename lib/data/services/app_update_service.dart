import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseTitle,
    required this.releaseNotes,
    required this.apkDownloadUrl,
    this.apkSizeBytes,
  });

  final String currentVersion;
  final String latestVersion;
  final String releaseTitle;
  final String releaseNotes;
  final String apkDownloadUrl;
  final int? apkSizeBytes;

  bool get hasUpdate =>
      AppUpdateService.isVersionNewer(latestVersion, currentVersion);

  String get formattedSize {
    final bytes = apkSizeBytes;
    if (bytes == null || bytes <= 0) return '';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

/// Servicio de auto-actualización vía GitHub Releases para Android.
/// Consulta el último release del repositorio, compara versión semántica,
/// descarga el APK con progreso en vivo y abre el instalador nativo de Android.
class AppUpdateService {
  AppUpdateService({http.Client? client}) : _client = client ?? http.Client();

  static const String githubOwner = 'Gaboum11';
  static const String githubRepo = 'Coach-Bro';

  static Uri get latestReleaseUri => Uri.https(
    'api.github.com',
    '/repos/$githubOwner/$githubRepo/releases/latest',
  );

  final http.Client _client;

  /// Compara dos versiones semánticas (ej: "v1.2.0" vs "1.1.0" o "1.1.0+3" vs "1.1.0+2").
  static bool isVersionNewer(String remoteRaw, String localRaw) {
    final remote = _parseVersion(remoteRaw);
    final local = _parseVersion(localRaw);
    for (var i = 0; i < 3; i++) {
      if (remote.parts[i] != local.parts[i]) {
        return remote.parts[i] > local.parts[i];
      }
    }
    if (remote.build != null && local.build != null) {
      return remote.build! > local.build!;
    }
    return false;
  }

  static ({List<int> parts, int? build}) _parseVersion(String raw) {
    var cleaned = raw.trim();
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }
    int? build;
    final plusIdx = cleaned.indexOf('+');
    if (plusIdx != -1) {
      build = int.tryParse(cleaned.substring(plusIdx + 1));
      cleaned = cleaned.substring(0, plusIdx);
    }
    final dashIdx = cleaned.indexOf('-');
    if (dashIdx != -1) {
      cleaned = cleaned.substring(0, dashIdx);
    }
    final segments = cleaned.split('.');
    final parts = <int>[
      segments.isNotEmpty ? (int.tryParse(segments[0]) ?? 0) : 0,
      segments.length > 1 ? (int.tryParse(segments[1]) ?? 0) : 0,
      segments.length > 2 ? (int.tryParse(segments[2]) ?? 0) : 0,
    ];
    return (parts: parts, build: build);
  }

  static AppUpdateInfo? parseLatestReleaseJson(
    Map<String, dynamic> json, {
    required String currentVersion,
  }) {
    final tagName = (json['tag_name'] as String?)?.trim();
    if (tagName == null || tagName.isEmpty) return null;

    final assets = (json['assets'] as List<dynamic>? ?? const []);
    Map<String, dynamic>? apkAsset;
    for (final raw in assets) {
      if (raw is! Map<String, dynamic>) continue;
      final name = (raw['name'] as String? ?? '').toLowerCase();
      if (name.endsWith('.apk')) {
        apkAsset = raw;
        break;
      }
    }
    if (apkAsset == null) return null;

    final downloadUrl = (apkAsset['browser_download_url'] as String?)?.trim();
    if (downloadUrl == null || downloadUrl.isEmpty) return null;

    final latestVersion = tagName.startsWith('v') || tagName.startsWith('V')
        ? tagName.substring(1)
        : tagName;
    final releaseTitle =
        (json['name'] as String?)?.trim().isNotEmpty == true
            ? (json['name'] as String).trim()
            : 'GymRat Tracker v$latestVersion';
    final releaseNotes = (json['body'] as String?)?.trim() ??
        'Mejoras de rendimiento y nuevas funciones con GymBro.';
    final sizeBytes = (apkAsset['size'] as num?)?.toInt();

    return AppUpdateInfo(
      currentVersion: currentVersion,
      latestVersion: latestVersion,
      releaseTitle: releaseTitle,
      releaseNotes: releaseNotes,
      apkDownloadUrl: downloadUrl,
      apkSizeBytes: sizeBytes,
    );
  }

  /// Consulta GitHub Releases. Devuelve `null` silenciosamente si no hay red
  /// o todavía no existe ningún release publicado.
  Future<AppUpdateInfo?> checkForUpdate() async {
    try {
      final pkg = await PackageInfo.fromPlatform();
      final currentVersion = pkg.version;
      final response = await _client
          .get(
            latestReleaseUri,
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'GymRat-Tracker-Updater',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      return parseLatestReleaseJson(decoded, currentVersion: currentVersion);
    } catch (_) {
      return null;
    }
  }

  /// Descarga el APK en el directorio temporal con reporte de progreso (0.0 a 1.0).
  Future<String> downloadApk(
    AppUpdateInfo info, {
    void Function(double progress)? onProgress,
  }) async {
    final request = http.Request('GET', Uri.parse(info.apkDownloadUrl));
    request.headers['User-Agent'] = 'GymRat-Tracker-Updater';

    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));
    if (streamed.statusCode != 200) {
      throw HttpException(
        'Error al descargar APK (HTTP ${streamed.statusCode})',
      );
    }

    final totalBytes = streamed.contentLength ?? info.apkSizeBytes ?? 0;
    final tempDir = await getTemporaryDirectory();
    final safeVer = info.latestVersion.replaceAll(RegExp(r'[^0-9a-zA-Z._-]'), '_');
    final filePath = p.join(tempDir.path, 'gymrat-tracker-$safeVer.apk');
    final file = File(filePath);
    final sink = file.openWrite();

    var received = 0;
    try {
      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (totalBytes > 0 && onProgress != null) {
          onProgress((received / totalBytes).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
    } finally {
      await sink.close();
    }

    onProgress?.call(1.0);
    return filePath;
  }

  /// Abre el instalador nativo de paquetes de Android para instalar el APK descargado.
  Future<OpenResult> installApk(String filePath) {
    return OpenFilex.open(
      filePath,
      type: 'application/vnd.android.package-archive',
    );
  }
}
