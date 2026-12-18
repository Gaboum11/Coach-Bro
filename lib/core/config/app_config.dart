/// Configuración de entorno inyectada vía `--dart-define`.
class AppConfig {
  const AppConfig._();

  /// API Key de Gemini inyectada con `--dart-define=GEMINI_API_KEY=...`.
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  /// Modelo de Gemini configurable (por defecto `gemini-2.5-flash`).
  /// Se puede cambiar con `--dart-define=GEMINI_MODEL=gemini-2.5-pro`.
  static const String geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.5-flash',
  );

  static bool get hasGeminiApiKey => geminiApiKey.trim().isNotEmpty;
}
