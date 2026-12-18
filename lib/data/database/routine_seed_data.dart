/// Definición estructurada de la rutina de 5 días para precarga en SQLite.
class SeedRoutineDay {
  const SeedRoutineDay({
    required this.dayNumber,
    required this.title,
    required this.focus,
    this.cardioFinisher,
    required this.exercises,
  });

  final int dayNumber;
  final String title;
  final String focus;
  final String? cardioFinisher;
  final List<SeedRoutineExercise> exercises;
}

class SeedRoutineExercise {
  const SeedRoutineExercise({
    required this.name,
    required this.targetSets,
    required this.targetReps,
    required this.restSeconds,
    this.technicalNotes,
    this.isSuperset = false,
    this.isDropSetLast = false,
    required this.variants,
  });

  final String name;
  final int targetSets;
  final String targetReps;
  final int restSeconds;
  final String? technicalNotes;
  final bool isSuperset;
  final bool isDropSetLast;
  final List<SeedExerciseVariant> variants;
}

class SeedExerciseVariant {
  const SeedExerciseVariant({required this.name, this.notes});

  final String name;
  final String? notes;
}

const List<SeedRoutineDay> kDefaultFiveDayRoutine = [
  SeedRoutineDay(
    dayNumber: 1,
    title: 'Día 1: Pecho y Tríceps',
    focus: 'Hipertrofia empuje horizontal + volumen de tríceps',
    cardioFinisher:
        '15 min caminadora inclinada (inclinación 10-12, velocidad 5.0-5.5 km/h).',
    exercises: [
      SeedRoutineExercise(
        name: 'Press de Banca (Barra/Mancuernas)',
        targetSets: 4,
        targetReps: '8-10',
        restSeconds: 120,
        technicalNotes:
            'Retracción escapular firme, baja controlado en 2-3s tocando pecho medio y empuja explosivo.',
        variants: [
          SeedExerciseVariant(
            name: 'Press en máquina convergente',
            notes: 'Ideal si los bancos libres están ocupados; enfócate en apretar al final.',
          ),
          SeedExerciseVariant(
            name: 'Press en multipower (Smith)',
            notes: 'Alinea la barra con la línea media del pecho para proteger hombros.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Press Inclinado con Mancuernas',
        targetSets: 4,
        targetReps: '10-12',
        restSeconds: 90,
        technicalNotes:
            'Banco a 30° para priorizar haz clavicular sin sobrecargar deltoides anterior.',
        variants: [
          SeedExerciseVariant(
            name: 'Press inclinado con barra',
            notes: 'Mantén codos ligeramente metidos a 45°.',
          ),
          SeedExerciseVariant(
            name: 'Press inclinado en máquina',
            notes: 'Ajusta el asiento para que los agarres queden a la altura del pecho superior.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Fondos en Paralelas (o máquina)',
        targetSets: 3,
        targetReps: '10-12',
        restSeconds: 90,
        technicalNotes:
            'Inclina ligeramente el torso hacia adelante para mayor reclutamiento de pectoral inferior.',
        variants: [
          SeedExerciseVariant(
            name: 'Press declinado',
            notes: 'Alternativa estable si las paralelas están ocupadas.',
          ),
          SeedExerciseVariant(
            name: 'Fondos entre bancos con lastre',
            notes: 'Controla la bajada para evitar estrés anterior en el hombro.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Aperturas en Peck Deck / Polea',
        targetSets: 3,
        targetReps: '15 (Última: Drop Set)',
        restSeconds: 60,
        isDropSetLast: true,
        technicalNotes:
            'Última serie en Drop Set: al llegar a 15 reps, baja 25-30% el peso y saca reps al fallo técnico.',
        variants: [
          SeedExerciseVariant(
            name: 'Aperturas con mancuernas en banco plano',
            notes: 'Mantén ligera flexión de codo y estira el pectoral sin perder tensión.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Superserie: Extensiones Tríceps Polea + Press Francés',
        targetSets: 3,
        targetReps: '12+12',
        restSeconds: 90,
        isSuperset: true,
        technicalNotes:
            'Realiza 12 extensiones en polea e inmediatamente 12 reps de press francés sin descanso entre ambos.',
        variants: [
          SeedExerciseVariant(
            name: 'Copa de tríceps a una mano + Patada en polea',
            notes: 'Mantén el codo fijo para aislar cabeza larga y lateral.',
          ),
        ],
      ),
    ],
  ),
  SeedRoutineDay(
    dayNumber: 2,
    title: 'Día 2: Espalda y Bíceps',
    focus: 'Amplitud dorsal, densidad media y congestión de bíceps',
    cardioFinisher:
        '10 min HIIT en bicicleta o remo (30s a tope / 30s suave).',
    exercises: [
      SeedRoutineExercise(
        name: 'Jalón al Pecho (agarre ancho)',
        targetSets: 4,
        targetReps: '10-12',
        restSeconds: 90,
        technicalNotes:
            'Inicia el movimiento deprimiendo escápulas y lleva los codos hacia abajo y atrás.',
        variants: [
          SeedExerciseVariant(
            name: 'Dominadas asistidas en máquina',
            notes: 'Recorrido completo estirando dorsales arriba.',
          ),
          SeedExerciseVariant(
            name: 'Jalón en máquina convergente',
            notes: 'Excelente estabilidad unilateral para exprimir el dorsal.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Remo con Barra o Remo Inclinado en Polea',
        targetSets: 4,
        targetReps: '8-10',
        restSeconds: 120,
        technicalNotes:
            'Espalda neutra, torso firme a 45° y lleva la barra/agarre hacia la cadera.',
        variants: [
          SeedExerciseVariant(
            name: 'Remo en máquina con apoyo al pecho (T-Bar)',
            notes: 'Elimina fatiga lumbar permitiendo sobrecarga segura.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Remo con Mancuerna a una mano',
        targetSets: 3,
        targetReps: '10/brazo (pausa 1s arriba)',
        restSeconds: 90,
        technicalNotes:
            'Pausa estricta de 1 segundo arriba apretando el dorsal sin rotar excesivamente el torso.',
        variants: [
          SeedExerciseVariant(
            name: 'Remo unilateral en polea baja',
            notes: 'Tensión constante desde el estiramiento completo.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Pull-over en polea alta',
        targetSets: 3,
        targetReps: '15',
        restSeconds: 60,
        technicalNotes:
            'Brazos semirrígidos, piensa en empujar con los codos hacia los bolsillos para aislar dorsal.',
        variants: [
          SeedExerciseVariant(
            name: 'Pull-over con mancuerna en banco plano',
            notes: 'Inhala profundo al bajar y contrae el dorsal al subir.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Superserie: Curl de Bíceps con Barra Z + Curl Martillo',
        targetSets: 4,
        targetReps: '10+12',
        restSeconds: 90,
        isSuperset: true,
        technicalNotes:
            'Sin balanceo lumbar; controla la excéntrica 2s en barra Z y pasa directo a martillo.',
        variants: [
          SeedExerciseVariant(
            name: 'Curl en polea baja + Curl inclinado con mancuernas',
            notes: 'Tensión constante + estiramiento completo de la cabeza larga.',
          ),
        ],
      ),
    ],
  ),
  SeedRoutineDay(
    dayNumber: 3,
    title: 'Día 3: Pierna Completa',
    focus: 'Cuádriceps, cadena posterior y gemelos con sobrecarga progresiva',
    cardioFinisher: null,
    exercises: [
      SeedRoutineExercise(
        name: 'Sentadilla Libre o Hack Squat',
        targetSets: 4,
        targetReps: '8-10',
        restSeconds: 120,
        technicalNotes:
            'Profundidad controlada rompiendo el paralelo, core en bracing y rodillas alineadas con puntas.',
        variants: [
          SeedExerciseVariant(
            name: 'Sentadilla en Multipower (Smith)',
            notes: 'Adelanta ligeramente los pies para máximo enfoque en cuádriceps.',
          ),
          SeedExerciseVariant(
            name: 'Sentadilla Copa pesada',
            notes: 'Eleva ligeramente los talones con discos si buscas más flexión de rodilla.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Prensa de Piernas',
        targetSets: 4,
        targetReps: '12 (pies juntos y abajo)',
        restSeconds: 90,
        technicalNotes:
            'Pies juntos en la parte baja de la plataforma sin despegar la zona lumbar del respaldo.',
        variants: [
          SeedExerciseVariant(
            name: 'Sentadilla Búlgara con mancuernas',
            notes: 'Torso erguido para enfatizar cuádriceps o ligeramente inclinado para glúteo.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Peso Muerto Rumano (barra o mancuernas)',
        targetSets: 4,
        targetReps: '10',
        restSeconds: 120,
        technicalNotes:
            'Bisagra pura de cadera llevando glúteos hacia atrás hasta sentir estiramiento máximo en isquios.',
        variants: [
          SeedExerciseVariant(
            name: 'Buenos días en máquina',
            notes: 'Mantén la espalda neutra en todo el recorrido.',
          ),
          SeedExerciseVariant(
            name: 'Hiperextensiones con disco',
            notes: 'Aprieta glúteos e isquiotibiales sin hiperextender la zona lumbar.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Superserie: Extensiones Cuádriceps (3x15) + Curl Femoral (3x12)',
        targetSets: 3,
        targetReps: '15+12',
        restSeconds: 90,
        isSuperset: true,
        technicalNotes:
            'Puedes hacerlo en bloques separados si ambas máquinas no están libres al mismo tiempo.',
        variants: [
          SeedExerciseVariant(
            name: 'Bloques separados: Extensiones Cuádriceps + Curl Femoral',
            notes: 'Completa las 3 series de cuádriceps primero y luego 3 de femoral.',
          ),
          SeedExerciseVariant(
            name: 'Sentadilla Sissy (talones elevados) + Curl femoral con mancuerna entre pies',
            notes: 'Alternativa completa con peso libre si ambas máquinas están ocupadas.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Elevación de Talones (Gemelos)',
        targetSets: 4,
        targetReps: '15-20',
        restSeconds: 60,
        technicalNotes:
            'Pausa de 1s en estiramiento abajo y 1s arriba para eliminar rebote del tendón de Aquiles.',
        variants: [
          SeedExerciseVariant(
            name: 'Gemelos en prensa de piernas',
            notes: 'Mantén rodillas con microflexión (sin bloquear) y rango completo.',
          ),
        ],
      ),
    ],
  ),
  SeedRoutineDay(
    dayNumber: 4,
    title: 'Día 4: Hombros y Core',
    focus: 'Estética en V, deltoides 3D y control de cintura',
    cardioFinisher:
        '20 min caminadora inclinada o elíptica a ritmo constante.',
    exercises: [
      SeedRoutineExercise(
        name: 'Press Militar (barra o mancuernas)',
        targetSets: 4,
        targetReps: '8-10',
        restSeconds: 120,
        technicalNotes:
            'Aprieta glúteos y abdomen para evitar arquear la espalda baja.',
        variants: [
          SeedExerciseVariant(
            name: 'Press de hombro en máquina',
            notes: 'Estabilidad total para llevar las series cerca del fallo.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Elevaciones Laterales con Mancuernas',
        targetSets: 4,
        targetReps: '15 (Última: Drop Set)',
        restSeconds: 60,
        isDropSetLast: true,
        technicalNotes:
            'Última serie en Drop Set. Sube en plano escapular guiando con los codos, sin encoger trapecio.',
        variants: [
          SeedExerciseVariant(
            name: 'Elevaciones laterales en polea baja',
            notes: 'Polea a altura de la muñeca para máxima tensión desde el inicio.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Pájaros / Face Pull en polea (posterior)',
        targetSets: 4,
        targetReps: '15',
        restSeconds: 60,
        technicalNotes:
            'Lleva la cuerda hacia la frente con rotación externa al final.',
        variants: [
          SeedExerciseVariant(
            name: 'Peck Deck invertido',
            notes: 'Piensa en empujar hacia los lados y atrás, no solo juntar escápulas.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Encogimientos de trapecio con mancuernas',
        targetSets: 3,
        targetReps: '12',
        restSeconds: 60,
        technicalNotes:
            'Elevación vertical limpia con pausa de 1s arriba, sin rotar los hombros.',
        variants: [
          SeedExerciseVariant(
            name: 'Encogimientos en máquina de gemelos de pie',
            notes: 'Permite cargar peso sin limitar por el agarre.',
          ),
          SeedExerciseVariant(
            name: 'Encogimientos con barra',
            notes: 'Usa straps si el agarre falla antes que el trapecio.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name:
            'Circuito Core (3 vueltas): Plancha 60s + Elevación piernas colgado (15) + Woodchoppers (12/lado) + Rueda abdominal (12)',
        targetSets: 3,
        targetReps: '60s + 15 + 12/lado + 12',
        restSeconds: 90,
        isSuperset: true,
        technicalNotes:
            'Elevación de piernas con retroversión pélvica real; Woodchoppers controlando oblicuos y cintura.',
        variants: [
          SeedExerciseVariant(
            name: 'Circuito Core en suelo (Plancha 60s + Leg Raises + Leñadores banda + Dead Bug)',
            notes: 'Usa esta opción si la barra de dominadas y la polea están ocupadas.',
          ),
        ],
      ),
    ],
  ),
  SeedRoutineDay(
    dayNumber: 5,
    title: 'Día 5: Upper/Lower Metabólico',
    focus: 'Gasto calórico elevado + bombeo de cuerpo completo en superseries',
    cardioFinisher:
        '15 min escaladora (StairMaster) a ritmo exigente.',
    exercises: [
      SeedRoutineExercise(
        name: 'Sentadilla Copa (Goblet) o Búlgara',
        targetSets: 3,
        targetReps: '10/pierna',
        restSeconds: 90,
        technicalNotes:
            'Ritmo fluido con control excéntrico para elevar frecuencia cardíaca y estimular piernas.',
        variants: [
          SeedExerciseVariant(
            name: 'Zancadas caminando con mancuernas',
            notes: 'Pasos largos y estables manteniendo el torso firme.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Superserie: Press Inclinado + Remo Sentado',
        targetSets: 4,
        targetReps: '10+10',
        restSeconds: 90,
        isSuperset: true,
        technicalNotes:
            'Antagonistas empuje/tracción para mantener alta densidad de entrenamiento.',
        variants: [
          SeedExerciseVariant(
            name: 'Press plano máquina + Jalón agarre neutro',
            notes: 'Transición rápida entre máquinas si el banco o polea están ocupados.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Superserie: Elevaciones Laterales + Jalón agarre cerrado',
        targetSets: 3,
        targetReps: '12+12',
        restSeconds: 60,
        isSuperset: true,
        technicalNotes:
            'Enfoque en silueta en V: deltoides lateral + dorsal bajo.',
        variants: [
          SeedExerciseVariant(
            name: 'Remo al mentón con barra Z + Jalón supino',
            notes: 'Agarre al ancho de los hombros en remo al mentón para cuidar muñecas.',
          ),
        ],
      ),
      SeedRoutineExercise(
        name: 'Superserie: Curl Bíceps + Copa Tríceps',
        targetSets: 3,
        targetReps: '12+12',
        restSeconds: 60,
        isSuperset: true,
        technicalNotes:
            'Bombeo final de brazos manteniendo descansos estrictos de 60s.',
        variants: [
          SeedExerciseVariant(
            name: 'Curl concentrado + Fondos en máquina',
            notes: 'Aislamiento máximo sin depender de poleas libres.',
          ),
        ],
      ),
    ],
  ),
];
