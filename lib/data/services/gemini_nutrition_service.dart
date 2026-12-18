import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../domain/models/nutrition_models.dart';

enum NutritionAiErrorType {
  missingApiKey,
  offline,
  invalidResponse,
  apiError,
}

class NutritionAiException implements Exception {
  const NutritionAiException({
    required this.type,
    required this.message,
  });

  final NutritionAiErrorType type;
  final String message;

  @override
  String toString() => 'NutritionAiException($type): $message';
}

/// Servicio modular conectado a la **Gemini Interactions API** (`/v1/interactions`)
/// usando `gemini-3.5-flash-lite` (o `gemini-4-hydrogen`) para análisis nutricional
/// multimodal con flujo Human-in-the-Loop y JSON estructurado.
class GeminiNutritionService {
  GeminiNutritionService({
    String? apiKey,
    String? modelName,
    http.Client? httpClient,
    Future<String?> Function()? apiKeyResolver,
  }) : _apiKey = (apiKey ?? AppConfig.geminiApiKey).trim(),
       _modelName = (modelName ?? AppConfig.geminiModel).trim(),
       _httpClient = httpClient ?? http.Client(),
       _apiKeyResolver = apiKeyResolver;

  static final Uri _interactionsEndpoint = Uri.parse(
    'https://generativelanguage.googleapis.com/v1/interactions',
  );

  final String _apiKey;
  final String _modelName;
  final http.Client _httpClient;
  final Future<String?> Function()? _apiKeyResolver;

  bool get isConfigured => _apiKey.isNotEmpty;

  String get _effectiveModel =>
      _modelName.isEmpty ? 'gemini-3.5-flash-lite' : _modelName;

  static const String _systemPrompt = '''
Eres Coach Bro, un nutricionista deportivo senior especializado en recomposición corporal (pérdida de grasa + hipertrofia, ~94 kg, meta 180 g de proteína diaria) con dominio de gastronomía latinoamericana y fitness.

Analiza la comida recibida (imagen y/o texto) y desglosa CADA alimento o ingrediente individual visible o mencionado.

REGLAS ESTRICTAS:
1. Responde EXCLUSIVAMENTE con un objeto JSON válido que cumpla el esquema solicitado.
2. Marca "necesita_aclaracion": true y agrega de 1 a 3 preguntas concretas en "preguntas_aclaracion" si:
   - Hay ambigüedad de alimento (ej. yuca vs papa, arroz blanco vs coliflor, pechuga vs muslo).
   - El método de cocción cambia significativamente las calorías (frito vs air fryer vs plancha, aceites/salsas ocultas).
   - No queda claro el gramaje o si tiene hueso/piel.
3. Siempre estima valores realistas en "items_detectados" incluso cuando "necesita_aclaracion" sea true, marcando "confianza" como "baja" o "media" en los ítems dudosos.
4. Cuando el usuario responda a tus preguntas de aclaración, recalcula con precisión los macros afectados, eleva su confianza a "alta" y marca "necesita_aclaracion": false con "preguntas_aclaracion": [].
''';

  static const Map<String, dynamic> _responseSchema = {
    'type': 'object',
    'properties': {
      'necesita_aclaracion': {'type': 'boolean'},
      'preguntas_aclaracion': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'id_item': {'type': 'string'},
            'pregunta': {'type': 'string'},
            'opciones_rapidas': {
              'type': 'array',
              'items': {'type': 'string'},
            },
          },
          'required': ['id_item', 'pregunta', 'opciones_rapidas'],
        },
      },
      'items_detectados': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'id_item': {'type': 'string'},
            'nombre': {'type': 'string'},
            'cantidad_estimada': {'type': 'string'},
            'confianza': {
              'type': 'string',
              'enum': ['alta', 'media', 'baja'],
            },
            'calorias': {'type': 'integer'},
            'proteina_g': {'type': 'number'},
            'carbohidratos_g': {'type': 'number'},
            'grasas_g': {'type': 'number'},
          },
          'required': [
            'id_item',
            'nombre',
            'cantidad_estimada',
            'confianza',
            'calorias',
            'proteina_g',
            'carbohidratos_g',
            'grasas_g',
          ],
        },
      },
      'feedback_coach': {'type': 'string'},
    },
    'required': [
      'necesita_aclaracion',
      'preguntas_aclaracion',
      'items_detectados',
      'feedback_coach',
    ],
  };

  /// Paso 1: Análisis visual y/o textual mediante Interactions API.
  Future<AiNutritionAnalysis> analyzeMeal({
    Uint8List? imageBytes,
    String imageMimeType = 'image/jpeg',
    String? userContext,
    required MealType mealType,
  }) async {
    if (imageBytes == null &&
        (userContext == null || userContext.trim().isEmpty)) {
      throw const NutritionAiException(
        type: NutritionAiErrorType.invalidResponse,
        message: 'Debes proporcionar una foto o una descripción de la comida.',
      );
    }

    final promptBuffer = StringBuffer()
      ..writeln('Tipo de comida: ${mealType.label}.')
      ..writeln(
        'Analiza esta comida para recomposición corporal y devuelve el JSON estructurado.',
      );

    if (userContext != null && userContext.trim().isNotEmpty) {
      promptBuffer.writeln('Contexto adicional del usuario: ${userContext.trim()}');
    }

    final inputBlocks = <Map<String, dynamic>>[
      {'type': 'text', 'text': promptBuffer.toString()},
      if (imageBytes != null)
        {
          'type': 'image',
          'data': base64Encode(imageBytes),
          'mime_type': imageMimeType,
        },
    ];

    return _createInteraction(input: inputBlocks);
  }

  /// Paso 2: Recálculo preciso usando `previous_interaction_id` (si existe) o
  /// reenviando la foto + respuestas del usuario.
  Future<AiNutritionAnalysis> refineMealWithClarifications({
    Uint8List? imageBytes,
    String imageMimeType = 'image/jpeg',
    required AiNutritionAnalysis previousAnalysis,
    required Map<String, String> questionAnswers,
    String? freeTextClarification,
    required MealType mealType,
  }) async {
    final previousItemsJson = jsonEncode(
      previousAnalysis.detectedItems
          .map(
            (i) => {
              'id_item': i.itemId,
              'nombre': i.name,
              'cantidad_estimada': i.estimatedQuantity,
              'confianza': i.confidence,
              'calorias': i.calories,
              'proteina_g': i.proteinG,
              'carbohidratos_g': i.carbsG,
              'grasas_g': i.fatG,
            },
          )
          .toList(),
    );

    final answersBuffer = StringBuffer();
    for (final q in previousAnalysis.questions) {
      final answer = questionAnswers[q.itemId];
      if (answer != null && answer.trim().isNotEmpty) {
        answersBuffer.writeln(
          '- Sobre ${q.itemId} ("${q.question}"): ${answer.trim()}',
        );
      }
    }
    if (freeTextClarification != null &&
        freeTextClarification.trim().isNotEmpty) {
      answersBuffer.writeln(
        '- Aclaración libre del usuario: ${freeTextClarification.trim()}',
      );
    }

    final prompt = '''
Tipo de comida: ${mealType.label}.
Este fue tu desglose previo:
$previousItemsJson

El usuario respondió a tus preguntas de aclaración:
$answersBuffer

Recalcula los macros exactos de los ítems dudosos manteniendo los ítems confirmados, actualiza "confianza" a "alta" donde corresponda, devuelve "necesita_aclaracion": false (con "preguntas_aclaracion": []) y actualiza "feedback_coach" con el análisis final.
''';

    final inputBlocks = <Map<String, dynamic>>[
      {'type': 'text', 'text': prompt},
      if (previousAnalysis.interactionId == null && imageBytes != null)
        {
          'type': 'image',
          'data': base64Encode(imageBytes),
          'mime_type': imageMimeType,
        },
    ];

    return _createInteraction(
      input: inputBlocks,
      previousInteractionId: previousAnalysis.interactionId,
    );
  }

  Future<AiNutritionAnalysis> _createInteraction({
    required List<Map<String, dynamic>> input,
    String? previousInteractionId,
  }) async {
    var resolvedKey = _apiKey;
    if (resolvedKey.isEmpty && _apiKeyResolver != null) {
      resolvedKey = (await _apiKeyResolver())?.trim() ?? '';
    }

    if (resolvedKey.isEmpty) {
      throw const NutritionAiException(
        type: NutritionAiErrorType.missingApiKey,
        message:
            'No hay API Key de Gemini configurada. Toca el ícono de llave (🔑) en Nutrición para guardarla en tu celular o registra tu comida en modo offline.',
      );
    }

    final payload = <String, dynamic>{
      'model': _effectiveModel,
      'system_instruction': _systemPrompt,
      'input': input,
      'response_format': {
        'type': 'text',
        'mime_type': 'application/json',
        'schema': _responseSchema,
      },
      'generation_config': {
        'temperature': 0.2,
      },
      'store': true,
      if (previousInteractionId != null)
        'previous_interaction_id': previousInteractionId,
    };

    try {
      final response = await _httpClient
          .post(
            _interactionsEndpoint,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': resolvedKey,
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 45));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final errorMsg = _extractApiErrorMessage(response.body);
        throw NutritionAiException(
          type: NutritionAiErrorType.apiError,
          message: 'Error de la API de Gemini (${response.statusCode}): $errorMsg',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const NutritionAiException(
          type: NutritionAiErrorType.invalidResponse,
          message: 'Respuesta inesperada de la Interactions API.',
        );
      }

      final interactionId = decoded['id']?.toString();
      final rawText = extractOutputTextFromInteraction(decoded);
      if (rawText == null || rawText.trim().isEmpty) {
        throw const NutritionAiException(
          type: NutritionAiErrorType.invalidResponse,
          message: 'Gemini devolvió una respuesta vacía. Intenta nuevamente.',
        );
      }

      return parseResponseJson(rawText, interactionId: interactionId);
    } on NutritionAiException {
      rethrow;
    } on SocketException {
      throw const NutritionAiException(
        type: NutritionAiErrorType.offline,
        message:
            'Sin conexión a internet. Puedes guardar tu comida manualmente o usar Alimentos Frecuentes en modo offline.',
      );
    } on http.ClientException {
      throw const NutritionAiException(
        type: NutritionAiErrorType.offline,
        message:
            'No hay conexión para consultar a Gemini. Usa el registro manual o Alimentos Frecuentes sin conexión.',
      );
    } catch (e) {
      throw NutritionAiException(
        type: NutritionAiErrorType.apiError,
        message: 'No se pudo completar el análisis nutricional: $e',
      );
    }
  }

  /// Extrae el texto generado desde `steps[].content[]` de la Interactions API.
  static String? extractOutputTextFromInteraction(Map<String, dynamic> json) {
    final steps = json['steps'];
    if (steps is! List) return null;

    final buffer = StringBuffer();
    for (final step in steps) {
      if (step is! Map<String, dynamic>) continue;
      if (step['type'] != 'model_output') continue;
      final content = step['content'];
      if (content is! List) continue;
      for (final part in content) {
        if (part is Map<String, dynamic> && part['type'] == 'text') {
          buffer.write(part['text'] ?? '');
        }
      }
    }
    final result = buffer.toString().trim();
    return result.isEmpty ? null : result;
  }

  static String _extractApiErrorMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is Map<String, dynamic> && error['message'] != null) {
          return error['message'].toString();
        }
        if (decoded['message'] != null) {
          return decoded['message'].toString();
        }
      }
    } catch (_) {}
    return body;
  }

  /// Parser resiliente expuesto para pruebas unitarias y limpieza de JSON.
  static AiNutritionAnalysis parseResponseJson(
    String rawText, {
    String? interactionId,
  }) {
    try {
      final cleaned = _extractJsonObject(rawText);
      final decoded = jsonDecode(cleaned);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('La raíz JSON debe ser un objeto.');
      }
      return AiNutritionAnalysis.fromJson(
        decoded,
        interactionId: interactionId,
      );
    } catch (e) {
      throw NutritionAiException(
        type: NutritionAiErrorType.invalidResponse,
        message: 'Formato JSON inválido recibido de la IA: $e',
      );
    }
  }

  static String _extractJsonObject(String text) {
    var trimmed = text.trim();
    if (trimmed.startsWith('```')) {
      trimmed = trimmed
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    final firstBrace = trimmed.indexOf('{');
    final lastBrace = trimmed.lastIndexOf('}');
    if (firstBrace != -1 && lastBrace != -1 && lastBrace > firstBrace) {
      return trimmed.substring(firstBrace, lastBrace + 1);
    }
    return trimmed;
  }
}
