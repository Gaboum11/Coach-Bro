# GymRat Tracker

Aplicación móvil **offline-first** en Flutter (Dart, Material 3, modo oscuro deportivo) diseñada para **recomposición corporal** (pérdida de grasa + hipertrofia) y seguimiento nutricional **Human-in-the-Loop** con **Gemini Multimodal** (`gemini-2.5-flash` / `gemini-2.5-pro`).

## Arquitectura

Clean Architecture + Feature-First con separación estricta entre capas:

- `lib/core/`: configuración `--dart-define`, constantes, tema oscuro Material 3 (verde neón `#C6FF00` + ámbar deportivo `#FFB300`), utilidades de fecha y conversión `kg ↔ lb`.
- `lib/domain/`: modelos inmutables y contratos de repositorios (`WorkoutRepository`, `NutritionRepository`, `ProgressRepository`).
- `lib/data/`: base de datos SQLite (`sqflite` / `sqflite_common_ffi`), script de precarga (`seed`) de los 5 días con todas sus variantes y cardio finishers, almacenamiento local de fotos y servicio `GeminiNutritionService`.
- `lib/presentation/`: estado reactivo con **Riverpod**, pantallas (Dashboard "Hoy", Rutina y Entrenamiento Activo con cronómetro flotante, Nutrición IA multimodal interactiva y Progreso/PRs).

## Cómo ejecutar

### 1. Instalar dependencias

```bash
flutter pub get
```

### 2. Ejecutar con Gemini API Key (recomendado)

```bash
flutter run --dart-define=GEMINI_API_KEY=TU_CLAVE_DE_GEMINI
```

Opcionalmente puedes elegir `gemini-2.5-pro` en lugar de `gemini-2.5-flash`:

```bash
flutter run \
  --dart-define=GEMINI_API_KEY=TU_CLAVE_DE_GEMINI \
  --dart-define=GEMINI_MODEL=gemini-2.5-pro
```

### 3. Ejecutar completamente Offline

El módulo de rutinas, registro de series/pesos, variantes, historial, PRs, peso corporal, pasos, alimentos frecuentes y registro manual de comidas funcionan **100% sin conexión** y sin requerir API Key:

```bash
flutter run
```

## Pruebas y análisis estático

```bash
flutter analyze
flutter test
```
