import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:google_generative_ai/google_generative_ai.dart';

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

/// Servicio modular conectado a Gemini (`gemini-2.5-flash` o `gemini-2.5-pro`)
/// para análisis nutricional multimodal con flujo Human-in-the-Loop.
class GeminiNutritionService {
  GeminiNutritionService({
    String? apiKey,
    String? modelName,
  }) : _apiKey = (apiKey ?? AppConfig.geminiApiKey).trim(),
       _modelName = (modelName ?? AppConfig.geminiModel).trim();

  final String _apiKey;
  final String _modelName;

  bool get isConfigured => _apiKey.isNotEmpty;

  static const String _systemPrompt = '''
Eres un nutricionista deportivo senior especializado en recomposición corporal (pérdida de grasa + hipertrofia, ~94 kg, meta 180 g de proteína diaria) con dominio de gastronomía latinoamericana y fitness.

Analiza la comida recibida (imagen y/o texto) y desglosa CADA alimento o ingrediente individual visible o mencionado.

REGLAS ESTRICTAS:
1. Responde EXCLUSIVAMENTE con un objeto JSON válido, sin texto adicional ni bloques markdown.
2. Usa exactamente esta estructura JSON:
{
  "necesita_aclaracion": boolean,
  "preguntas_aclaracion": [
    {
      "id_item": "item_2",
      "pregunta": "Pregunta concreta y útil sobre método de cocción, tipo de alimento o porción.",
      "opciones_rapidas": ["Opción 1 (~150g)", "Opción 2 (~150g)", "Otro"]
    }
  ],
  "items_detectados": [
    {
      "id_item": "item_1",
      "nombre": "Nombre específico del ingrediente",
      "cantidad_estimada": "180 g",
      "confianza": "alta" | "media" | "baja",
      "calorias": 340,
      "proteina_g": 38.0,
      "carbohidratos_g": 0.0,
      "grasas_g": 20.0
    }
  ],
  "feedback_coach": "Consejo breve, práctico y directo orientado a recomposición corporal (proteína, saciedad o ahorro calórico)."
}
3. Marca "necesita_aclaracion": true y agrega de 1 a 3 preguntas concretas en "preguntas_aclaracion" si:
   - Hay ambigüedad de alimento (ej. yuca vs papa, arroz blanco vs coliflor, pechuga vs muslo).
   - El método de cocción cambia significativamente las calorías (frito vs air fryer vs plancha, aceites/salsas ocultas).
   - No queda claro el gramaje o si tiene hueso/piel.
4. Siempre estima valores realistas en "items_detectados" incluso cuando "necesita_aclaracion" sea true, marcando "confianza" como "baja" o "media" en los ítems dudosos.
5. Cuando el usuario responda a tus preguntas de aclaración, recalcula con precisión los macros afectados, eleva su confianza a "alta" y marca "necesita_aclaracion": false salvo que falte algo crítico.
''';

  GenerativeModel _createModel() {
    if (_apiKey.isEmpty) {
      throw const NutritionAiException(
        type: NutritionAiErrorType.missingApiKey,
        message:
            'No se configuró GEMINI_API_KEY. Ejecuta la app con --dart-define=GEMINI_API_KEY=TU_CLAVE o registra ingredientes manualmente en modo offline.',
      );
    }

    return GenerativeModel(
      model: _modelName.isEmpty ? 'gemini-2.5-flash' : _modelName,
      apiKey: _apiKey,
      systemInstruction: Content.system(_systemPrompt),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        temperature: 0.2,
      ),
    );
  }

  /// Paso 1: Análisis visual y/o textual con detección de ambigüedades.
  Future<AiNutritionAnalysis> analyzeMeal({
    Uint8List? imageBytes,
    String imageMimeType = 'image/jpeg',
    String? userContext,
    required MealType mealType,
  }) async {
    if (imageBytes == null && (userContext == null || userContext.trim().isEmpty)) {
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

    final parts = <Part>[
      TextPart(promptBuffer.toString()),
      if (imageBytes != null) DataPart(imageMimeType, imageBytes),
    ];

    return _executeRequest([Content.multi(parts)]);
  }

  /// Paso 2: Recálculo preciso reenviando la foto original + respuestas del usuario.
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
    if (freeTextClarification != null && freeTextClarification.trim().isNotEmpty) {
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

    final parts = <Part>[
      TextPart(prompt),
      if (imageBytes != null) DataPart(imageMimeType, imageBytes),
    ];

    return _executeRequest([Content.multi(parts)]);
  }

  Future<AiNutritionAnalysis> _executeRequest(List<Content> contents) async {
    final model = _createModel();
    try {
      final response = await model.generateContent(contents);
      final rawText = response.text;
      if (rawText == null || rawText.trim().isEmpty) {
        throw const NutritionAiException(
          type: NutritionAiErrorType.invalidResponse,
          message: 'Gemini devolvió una respuesta vacía. Intenta nuevamente.',
        );
      }
      return parseResponseJson(rawText);
    } on NutritionAiException {
      rethrow;
    } on SocketException {
      throw const NutritionAiException(
        type: NutritionAiErrorType.offline,
        message:
            'Sin conexión a internet. Puedes guardar tu comida manualmente o usar Alimentos Frecuentes en modo offline.',
      );
    } on GenerativeAIException catch (e) {
      final lower = e.message.toLowerCase();
      if (lower.contains('socket') ||
          lower.contains('failed host lookup') ||
          lower.contains('network')) {
        throw const NutritionAiException(
          type: NutritionAiErrorType.offline,
          message:
              'No hay conexión para consultar a Gemini. Usa el registro manual o Alimentos Frecuentes sin conexión.',
        );
      }
      throw NutritionAiException(
        type: NutritionAiErrorType.apiError,
        message: 'Error de la API de Gemini: ${e.message}',
      );
    } catch (e) {
      throw NutritionAiException(
        type: NutritionAiErrorType.apiError,
        message: 'No se pudo completar el análisis nutricional: $e',
      );
    }
  }

  /// Parser resiliente expuesto para pruebas unitarias y limpieza de JSON.
  static AiNutritionAnalysis parseResponseJson(String rawText) {
    try {
      final cleaned = _extractJsonObject(rawText);
      final decoded = jsonDecode(cleaned);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('La raíz JSON debe ser un objeto.');
      }
      return AiNutritionAnalysis.fromJson(decoded);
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
