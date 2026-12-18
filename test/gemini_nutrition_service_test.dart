import 'package:flutter_test/flutter_test.dart';
import 'package:gymrat_tracker/data/services/gemini_nutrition_service.dart';
import 'package:gymrat_tracker/domain/models/nutrition_models.dart';

void main() {
  test('parses structured Gemini multimodal JSON with clarification questions', () {
    const sampleJson = '''
```json
{
  "necesita_aclaracion": true,
  "preguntas_aclaracion": [
    {
      "id_item": "item_2",
      "pregunta": "¿Ese trozo blanco es yuca cocida o papa, y aproximadamente qué tamaño tiene?",
      "opciones_rapidas": ["Yuca cocida (~150g)", "Papa cocida (~150g)", "Otro"]
    }
  ],
  "items_detectados": [
    {
      "id_item": "item_1",
      "nombre": "Costilla de res en sopa (sin hueso)",
      "cantidad_estimada": "180 g",
      "confianza": "alta",
      "calorias": 340,
      "proteina_g": 38.0,
      "carbohidratos_g": 0.0,
      "grasas_g": 20.0
    },
    {
      "id_item": "item_2",
      "nombre": "Tubérculo blanco cocido",
      "cantidad_estimada": "150 g",
      "confianza": "baja",
      "calorias": 180,
      "proteina_g": 2.0,
      "carbohidratos_g": 42.0,
      "grasas_g": 0.3
    }
  ],
  "feedback_coach": "Buena carga de proteína y carbohidratos limpios para entrenar pierna; si retiras los bordes de grasa blanca ahorras ~140 kcal."
}
```
''';

    final analysis = GeminiNutritionService.parseResponseJson(sampleJson);

    expect(analysis.needsClarification, isTrue);
    expect(analysis.shouldShowClarificationCard, isTrue);
    expect(analysis.questions.length, 1);
    expect(analysis.questions.first.itemId, 'item_2');
    expect(analysis.questions.first.quickOptions.length, 3);
    expect(analysis.detectedItems.length, 2);
    expect(analysis.detectedItems.first.proteinG, 38.0);
    expect(analysis.detectedItems[1].isUncertain, isTrue);
    expect(analysis.coachFeedback, contains('ahorras ~140 kcal'));
  });

  test('scales MealItem macros proportionally when user edits grams', () {
    const item = MealItem(
      name: 'Pechuga de pollo',
      estimatedQuantity: '100 g',
      grams: 100,
      calories: 165,
      proteinG: 31.0,
      carbsG: 0.0,
      fatG: 3.6,
    );

    final scaled = item.scaledToGrams(200);
    expect(scaled.grams, 200);
    expect(scaled.estimatedQuantity, '200 g');
    expect(scaled.calories, 330);
    expect(scaled.proteinG, 62.0);
    expect(scaled.fatG, 7.2);
    expect(scaled.confidence, 'confirmada');
  });

  test('throws NutritionAiException when API key is missing', () async {
    final service = GeminiNutritionService(apiKey: '');

    expect(
      () => service.analyzeMeal(
        userContext: '200g pechuga y arroz',
        mealType: MealType.lunch,
      ),
      throwsA(
        isA<NutritionAiException>().having(
          (e) => e.type,
          'type',
          NutritionAiErrorType.missingApiKey,
        ),
      ),
    );
  });

  test('extracts structured JSON text from Gemini Interactions API steps', () {
    final interactionJson = <String, dynamic>{
      'id': 'v1_abc123',
      'status': 'completed',
      'steps': [
        {
          'type': 'thought',
          'summary': 'Analizando plato...',
        },
        {
          'type': 'model_output',
          'content': [
            {
              'type': 'text',
              'text':
                  '{"necesita_aclaracion":false,"preguntas_aclaracion":[],"items_detectados":[],"feedback_coach":"Todo claro."}',
            },
          ],
        },
      ],
    };

    final raw = GeminiNutritionService.extractOutputTextFromInteraction(
      interactionJson,
    );
    expect(raw, isNotNull);
    final parsed = GeminiNutritionService.parseResponseJson(
      raw!,
      interactionId: interactionJson['id'] as String,
    );
    expect(parsed.interactionId, 'v1_abc123');
    expect(parsed.needsClarification, isFalse);
    expect(parsed.coachFeedback, 'Todo claro.');
  });
}
