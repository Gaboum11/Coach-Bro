import 'routine_seed_data.dart';

/// Plantilla de rutina completa seleccionable y analizable por GymBro.
class RoutineTemplate {
  const RoutineTemplate({
    required this.id,
    required this.name,
    required this.shortTag,
    required this.daysPerWeek,
    required this.goalSummary,
    required this.idealFor,
    required this.days,
  });

  final String id;
  final String name;
  final String shortTag;
  final int daysPerWeek;
  final String goalSummary;
  final String idealFor;
  final List<SeedRoutineDay> days;
}

const String kDefaultRoutineTemplateId = 'recomp_5d';
const String kActiveRoutineTemplateKey = 'active_routine_template_id';

/// Catálogo offline de rutinas diseñadas para recomposición corporal,
/// hipertrofia y fuerza. Todas usan ejercicios con ilustraciones Nano 1 a 1.
const List<RoutineTemplate> kRoutineTemplates = [
  RoutineTemplate(
    id: 'recomp_5d',
    name: 'Recomposición 5 Días',
    shortTag: '5 días · Estética en V',
    daysPerWeek: 5,
    goalSummary: 'Pérdida de grasa + hipertrofia con enfoque en torso en V y cardio finisher.',
    idealFor: 'Tienes 5 días/semana y buscas máxima definición y volumen por grupo muscular.',
    days: kDefaultFiveDayRoutine,
  ),
  RoutineTemplate(
    id: 'upper_lower_4d',
    name: 'Torso / Pierna 4 Días',
    shortTag: '4 días · Frecuencia 2',
    daysPerWeek: 4,
    goalSummary: 'Entrena cada músculo 2 veces por semana con excelente recuperación.',
    idealFor: 'Tienes 4 días/semana y quieres progresar rápido en fuerza e hipertrofia.',
    days: [
      SeedRoutineDay(
        dayNumber: 1,
        title: 'Día 1: Torso A (Fuerza)',
        focus: 'Empuje y tracción pesados con progresión de cargas',
        cardioFinisher: '15 min caminadora inclinada (inclinación 10, vel. 5.2 km/h).',
        exercises: [
          SeedRoutineExercise(
            name: 'Press de Banca (Barra/Mancuernas)',
            targetSets: 4,
            targetReps: '6-8',
            restSeconds: 120,
            technicalNotes: 'Retrae escápulas y controla la bajada en 2-3s.',
            variants: [
              SeedExerciseVariant(name: 'Press en máquina convergente'),
              SeedExerciseVariant(name: 'Press en multipower (Smith)'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Remo con Barra o Remo Inclinado en Polea',
            targetSets: 4,
            targetReps: '8-10',
            restSeconds: 120,
            technicalNotes: 'Espalda neutra y tira hacia la cadera.',
            variants: [
              SeedExerciseVariant(name: 'Remo en máquina con apoyo al pecho (T-Bar)'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Press Militar (barra o mancuernas)',
            targetSets: 3,
            targetReps: '8-10',
            restSeconds: 90,
            technicalNotes: 'Core apretado para proteger la zona lumbar.',
            variants: [
              SeedExerciseVariant(name: 'Press de hombro en máquina'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Jalón al Pecho (agarre ancho)',
            targetSets: 3,
            targetReps: '10-12',
            restSeconds: 90,
            technicalNotes: 'Codos hacia tus costillas apretando el dorsal.',
            variants: [
              SeedExerciseVariant(name: 'Dominadas asistidas en máquina'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Superserie: Curl de Bíceps con Barra Z + Extensiones Tríceps Polea',
            targetSets: 3,
            targetReps: '12+12',
            restSeconds: 60,
            isSuperset: true,
            variants: [
              SeedExerciseVariant(name: 'Curl en polea baja + Copa tríceps'),
            ],
          ),
        ],
      ),
      SeedRoutineDay(
        dayNumber: 2,
        title: 'Día 2: Pierna A (Cuádriceps)',
        focus: 'Sentadilla pesada, prensa y estabilidad de core',
        cardioFinisher: null,
        exercises: [
          SeedRoutineExercise(
            name: 'Sentadilla Libre o Hack Squat',
            targetSets: 4,
            targetReps: '8-10',
            restSeconds: 120,
            variants: [
              SeedExerciseVariant(name: 'Sentadilla en Multipower (Smith)'),
              SeedExerciseVariant(name: 'Sentadilla Copa pesada'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Prensa de Piernas',
            targetSets: 4,
            targetReps: '12',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Sentadilla Búlgara con mancuernas'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Extensiones Cuádriceps en máquina',
            targetSets: 3,
            targetReps: '15',
            restSeconds: 60,
            isDropSetLast: true,
            variants: [
              SeedExerciseVariant(name: 'Zancadas caminando con mancuernas'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Elevación de Talones (Gemelos)',
            targetSets: 4,
            targetReps: '15-20',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Gemelos en prensa de piernas'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Circuito Core (3 vueltas): Plancha 60s + Rueda abdominal (12)',
            targetSets: 3,
            targetReps: '60s + 12',
            restSeconds: 60,
            isSuperset: true,
            variants: [
              SeedExerciseVariant(name: 'Circuito Core en suelo'),
            ],
          ),
        ],
      ),
      SeedRoutineDay(
        dayNumber: 3,
        title: 'Día 3: Torso B (Hipertrofia)',
        focus: 'Pecho superior, amplitud dorsal y deltoides 3D',
        cardioFinisher: '15 min escaladora (StairMaster) a ritmo constante.',
        exercises: [
          SeedRoutineExercise(
            name: 'Press Inclinado con Mancuernas',
            targetSets: 4,
            targetReps: '10-12',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Press inclinado en máquina'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Remo con Mancuerna a una mano',
            targetSets: 3,
            targetReps: '10/brazo',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Remo unilateral en polea baja'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Aperturas en Peck Deck / Polea',
            targetSets: 3,
            targetReps: '15',
            restSeconds: 60,
            isDropSetLast: true,
            variants: [
              SeedExerciseVariant(name: 'Fondos en Paralelas (o máquina)'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Elevaciones Laterales con Mancuernas',
            targetSets: 4,
            targetReps: '15',
            restSeconds: 60,
            isDropSetLast: true,
            variants: [
              SeedExerciseVariant(name: 'Elevaciones laterales en polea baja'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Pájaros / Face Pull en polea (posterior)',
            targetSets: 3,
            targetReps: '15',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Peck Deck invertido'),
            ],
          ),
        ],
      ),
      SeedRoutineDay(
        dayNumber: 4,
        title: 'Día 4: Pierna B (Posterior y Glúteo)',
        focus: 'Isquios, glúteos y resistencia metabólica',
        cardioFinisher: '10 min HIIT en bicicleta o remo (30s a tope / 30s suave).',
        exercises: [
          SeedRoutineExercise(
            name: 'Peso Muerto Rumano (barra o mancuernas)',
            targetSets: 4,
            targetReps: '8-10',
            restSeconds: 120,
            variants: [
              SeedExerciseVariant(name: 'Hiperextensiones con disco'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Sentadilla Copa (Goblet) o Búlgara',
            targetSets: 3,
            targetReps: '10/pierna',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Zancadas caminando con mancuernas'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Curl Femoral en máquina',
            targetSets: 4,
            targetReps: '12',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Curl femoral con mancuerna entre pies'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Elevación de Talones (Gemelos)',
            targetSets: 4,
            targetReps: '15-20',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Gemelos en prensa de piernas'),
            ],
          ),
        ],
      ),
    ],
  ),
  RoutineTemplate(
    id: 'ppl_3d',
    name: 'Push / Pull / Legs (PPL)',
    shortTag: '3 o 6 días · Clásico',
    daysPerWeek: 3,
    goalSummary: 'Divide por patrones de movimiento: Empuje, Tirón y Pierna.',
    idealFor: 'Puedes rotarlo 3 días/semana o repetir el ciclo para 6 días de alta intensidad.',
    days: [
      SeedRoutineDay(
        dayNumber: 1,
        title: 'Día 1: Push (Empuje)',
        focus: 'Pecho, hombros anteriores/laterales y tríceps',
        cardioFinisher: '15 min caminadora inclinada.',
        exercises: [
          SeedRoutineExercise(
            name: 'Press de Banca (Barra/Mancuernas)',
            targetSets: 4,
            targetReps: '8-10',
            restSeconds: 120,
            variants: [
              SeedExerciseVariant(name: 'Press en máquina convergente'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Press Inclinado con Mancuernas',
            targetSets: 3,
            targetReps: '10-12',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Press inclinado en máquina'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Press Militar (barra o mancuernas)',
            targetSets: 3,
            targetReps: '8-10',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Press de hombro en máquina'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Elevaciones Laterales con Mancuernas',
            targetSets: 4,
            targetReps: '15',
            restSeconds: 60,
            isDropSetLast: true,
            variants: [
              SeedExerciseVariant(name: 'Elevaciones laterales en polea baja'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Extensiones Tríceps Polea',
            targetSets: 3,
            targetReps: '12-15',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Fondos en Paralelas (o máquina)'),
            ],
          ),
        ],
      ),
      SeedRoutineDay(
        dayNumber: 2,
        title: 'Día 2: Pull (Tirón)',
        focus: 'Espalda completa, deltoides posterior y bíceps',
        cardioFinisher: '10 min HIIT en remo o bici.',
        exercises: [
          SeedRoutineExercise(
            name: 'Jalón al Pecho (agarre ancho)',
            targetSets: 4,
            targetReps: '10-12',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Dominadas asistidas en máquina'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Remo con Barra o Remo Inclinado en Polea',
            targetSets: 4,
            targetReps: '8-10',
            restSeconds: 120,
            variants: [
              SeedExerciseVariant(name: 'Remo con Mancuerna a una mano'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Pull-over en polea alta',
            targetSets: 3,
            targetReps: '15',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Pull-over con mancuerna en banco plano'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Pájaros / Face Pull en polea (posterior)',
            targetSets: 3,
            targetReps: '15',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Peck Deck invertido'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Curl de Bíceps con Barra Z',
            targetSets: 4,
            targetReps: '10-12',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Curl en polea baja'),
            ],
          ),
        ],
      ),
      SeedRoutineDay(
        dayNumber: 3,
        title: 'Día 3: Legs (Pierna y Core)',
        focus: 'Cuádriceps, femoral, gemelos y abdomen',
        cardioFinisher: null,
        exercises: [
          SeedRoutineExercise(
            name: 'Sentadilla Libre o Hack Squat',
            targetSets: 4,
            targetReps: '8-10',
            restSeconds: 120,
            variants: [
              SeedExerciseVariant(name: 'Prensa de Piernas'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Peso Muerto Rumano (barra o mancuernas)',
            targetSets: 4,
            targetReps: '10',
            restSeconds: 120,
            variants: [
              SeedExerciseVariant(name: 'Hiperextensiones con disco'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Extensiones Cuádriceps en máquina',
            targetSets: 3,
            targetReps: '15',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Sentadilla Copa (Goblet)'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Curl Femoral en máquina',
            targetSets: 3,
            targetReps: '12',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Zancadas caminando con mancuernas'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Circuito Core (3 vueltas): Plancha 60s + Rueda abdominal (12)',
            targetSets: 3,
            targetReps: '60s + 12',
            restSeconds: 60,
            isSuperset: true,
            variants: [
              SeedExerciseVariant(name: 'Elevación de Talones (Gemelos)'),
            ],
          ),
        ],
      ),
    ],
  ),
  RoutineTemplate(
    id: 'fullbody_3d',
    name: 'Full Body Metabólico 3 Días',
    shortTag: '3 días · Semanas ocupadas',
    daysPerWeek: 3,
    goalSummary: 'Máximo estímulo hormonal y gasto calórico entrenando solo 3 días.',
    idealFor: 'Semanas con exámenes o poco tiempo sin perder masa muscular.',
    days: [
      SeedRoutineDay(
        dayNumber: 1,
        title: 'Día 1: Full Body A',
        focus: 'Básicos compuestos de cuerpo completo',
        cardioFinisher: '15 min caminadora inclinada.',
        exercises: [
          SeedRoutineExercise(
            name: 'Sentadilla Libre o Hack Squat',
            targetSets: 4,
            targetReps: '8-10',
            restSeconds: 120,
            variants: [
              SeedExerciseVariant(name: 'Prensa de Piernas'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Press de Banca (Barra/Mancuernas)',
            targetSets: 4,
            targetReps: '8-10',
            restSeconds: 120,
            variants: [
              SeedExerciseVariant(name: 'Press en máquina convergente'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Remo con Barra o Remo Inclinado en Polea',
            targetSets: 4,
            targetReps: '10',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Remo con Mancuerna a una mano'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Elevaciones Laterales con Mancuernas',
            targetSets: 3,
            targetReps: '15',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Pájaros / Face Pull en polea (posterior)'),
            ],
          ),
        ],
      ),
      SeedRoutineDay(
        dayNumber: 2,
        title: 'Día 2: Full Body B',
        focus: 'Cadena posterior, empuje inclinado y dorsal',
        cardioFinisher: '12 min escaladora (StairMaster).',
        exercises: [
          SeedRoutineExercise(
            name: 'Peso Muerto Rumano (barra o mancuernas)',
            targetSets: 4,
            targetReps: '10',
            restSeconds: 120,
            variants: [
              SeedExerciseVariant(name: 'Curl Femoral en máquina'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Press Inclinado con Mancuernas',
            targetSets: 4,
            targetReps: '10-12',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Fondos en Paralelas (o máquina)'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Jalón al Pecho (agarre ancho)',
            targetSets: 4,
            targetReps: '10-12',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Pull-over en polea alta'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Circuito Core (3 vueltas): Plancha 60s + Rueda abdominal (12)',
            targetSets: 3,
            targetReps: '60s + 12',
            restSeconds: 60,
            isSuperset: true,
            variants: [
              SeedExerciseVariant(name: 'Elevación de Talones (Gemelos)'),
            ],
          ),
        ],
      ),
      SeedRoutineDay(
        dayNumber: 3,
        title: 'Día 3: Full Body C',
        focus: 'Pierna unilateral, hombros y bombeo de brazos',
        cardioFinisher: '10 min HIIT en bicicleta.',
        exercises: [
          SeedRoutineExercise(
            name: 'Sentadilla Copa (Goblet) o Búlgara',
            targetSets: 3,
            targetReps: '10/pierna',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Zancadas caminando con mancuernas'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Press Militar (barra o mancuernas)',
            targetSets: 4,
            targetReps: '8-10',
            restSeconds: 90,
            variants: [
              SeedExerciseVariant(name: 'Press de hombro en máquina'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Aperturas en Peck Deck / Polea',
            targetSets: 3,
            targetReps: '15',
            restSeconds: 60,
            variants: [
              SeedExerciseVariant(name: 'Remo con Mancuerna a una mano'),
            ],
          ),
          SeedRoutineExercise(
            name: 'Superserie: Curl de Bíceps con Barra Z + Extensiones Tríceps Polea',
            targetSets: 3,
            targetReps: '12+12',
            restSeconds: 60,
            isSuperset: true,
            variants: [
              SeedExerciseVariant(name: 'Curl en polea baja + Fondos en máquina'),
            ],
          ),
        ],
      ),
    ],
  ),
];

RoutineTemplate routineTemplateById(String? id) {
  for (final t in kRoutineTemplates) {
    if (t.id == id) return t;
  }
  return kRoutineTemplates.first;
}
