// Coach training plans as plain data.
//
// A plan is a list of workouts that rotate (A, B, A, B ...). Each slot has a
// main exercise, its rep range, rest, a load step for progression and
// alternatives for when the machine is taken. Exercise ids are GymMane
// catalogue ids, plus coach custom exercises defined below.
//
// Plans live in [kCoachPlans]. Changing a plan's data: bump its
// [CoachPlan.version] so installed apps re-apply it.

import '../models/exercise.dart';

/// How a slot is logged.
enum SlotMode { weight, time, cardio }

/// Load step used when progressing. [dumbbell] means "next dumbbell in the
/// gym's rack" (GymMane snaps to the place's dumbbell list), with [kg] as the
/// fallback when no rack is set.
class LoadStep {
  const LoadStep(this.kg, {this.dumbbell = false});
  final double kg;
  final bool dumbbell;

  static const machine = LoadStep(2.5);
  static const heavyMachine = LoadStep(5);
  static const dumbbells = LoadStep(2, dumbbell: true);
}

class CoachSlot {
  const CoachSlot({
    required this.id,
    required this.exercise,
    required this.sets,
    this.low = 0,
    this.high = 0,
    this.seconds = 0,
    required this.rest,
    this.step = LoadStep.machine,
    this.alternatives = const [],
    this.altRanges = const {},
    this.note = '',
    this.supersetWithNext = false,
    this.mode = SlotMode.weight,
    this.warmup = true,
  });

  /// Stable slot key inside the routine (the main exercise id).
  final String id;
  final String exercise;
  final int sets;
  final int low;
  final int high;

  /// Target per set for [SlotMode.time] (seconds) or total for cardio.
  final int seconds;
  final int rest;
  final LoadStep step;
  final List<String> alternatives;

  /// Rep ranges for alternatives that differ from the main one.
  final Map<String, (int, int)> altRanges;
  final String note;
  final bool supersetWithNext;
  final SlotMode mode;

  /// One light set at 50 % before the working sets.
  final bool warmup;

  bool get progresses => mode == SlotMode.weight;
}

class CoachWorkout {
  const CoachWorkout({required this.id, required this.name, required this.slots});
  final String id;
  final String name;
  final List<CoachSlot> slots;

  /// Rough session length in minutes: 5 min warm-up on the bike, per working
  /// set about 40 s of work plus the rest, 1.5 min per warm-up set and 1 min
  /// to move between machines.
  int get minutes {
    var sec = 5 * 60;
    for (final s in slots) {
      sec += switch (s.mode) {
        SlotMode.weight => s.sets * (40 + s.rest) + (s.warmup ? 90 : 0) + 60,
        SlotMode.time => s.sets * (s.seconds + s.rest) + 60,
        SlotMode.cardio => s.seconds + 120,
      };
    }
    return (sec / 60).round();
  }
}

class CoachPlan {
  const CoachPlan({
    required this.id,
    required this.version,
    required this.workouts,
    this.name = '',
    this.blurb = '',
    this.perWeek = 3,
    this.cardio = '30 min',
    this.cardioStart = '',
  });
  final String id;
  final String name;
  final String blurb;

  /// Cardio after strength, as "So funktioniert's" states it ("35–40 min"),
  /// and an optional note for the first weeks on the plan.
  final String cardio;
  final String cardioStart;

  /// Sessions per week the plan is built for.
  final int perWeek;

  /// Bump when the plan data changes so the app re-applies it.
  final int version;
  final List<CoachWorkout> workouts;

  Iterable<CoachSlot> get slots => workouts.expand((w) => w.slots);

  /// Every exercise the plan can use, main and alternatives.
  Set<String> get exerciseIds => {
        for (final s in slots) ...[s.exercise, ...s.alternatives],
      };
}

// --- Custom exercises the catalogue lacks -----------------------------------

const String kLatMachineId = 'coach-lat-machine';

const List<Exercise> kCoachCustomExercises = [
  Exercise(
    id: kLatMachineId,
    name: 'Latzug-Maschine',
    primary: 'back',
    secondary: ['biceps'],
    equipment: 'Machine',
    difficulty: 'Beginner',
    art: 'lat-pulldown',
    steps: [
      'Stell die Sitzhöhe so ein, dass die Oberschenkel fest unter den Polstern liegen.',
      'Greif die Griffe etwas breiter als schulterbreit, Brust raus.',
      'Zieh die Ellbogen nach unten zu den Hüften, bis die Griffe auf Kinnhöhe sind.',
      'Kurz halten, dann kontrolliert nach oben, bis die Arme fast gestreckt sind.',
    ],
  ),
];

/// Custom exercises the user should know about (shown in the Phase report).
const List<String> kCoachMissingFromCatalog = ['Latzug-Maschine'];

// --- Phase 1: full body A/B -------------------------------------------------

const CoachPlan kCoachPlanAB = CoachPlan(
  id: 'ab',
  cardio: '35–40 min',
  cardioStart: 'Die ersten 2 Wochen reichen 20–25 min.',
  version: 2,
  name: 'Plan A/B · Ganzkörper',
  blurb: 'Einstieg: Maschinen und Kurzhanteln, 8–12 Wdh., 3× pro Woche.',
  workouts: [
    CoachWorkout(id: 'coach-a', name: 'Training A', slots: [
      CoachSlot(
        id: '7zdxRTl', // Leg Press
        exercise: '7zdxRTl',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.heavyMachine,
        alternatives: ['yn8yg1r'], // Dumbbell Goblet Squat
      ),
      CoachSlot(
        id: 'WbNq5Xu', // Machine Chest Press
        exercise: 'WbNq5Xu',
        sets: 3, low: 8, high: 12, rest: 120,
        alternatives: ['SpYC0Kp'], // Dumbbell Bench Press
      ),
      CoachSlot(
        id: 'wide-grip-lat-pulldown',
        exercise: 'wide-grip-lat-pulldown',
        sets: 3, low: 8, high: 12, rest: 120,
        alternatives: [kLatMachineId],
      ),
      CoachSlot(
        id: 'nUwVh7b', // Dumbbell Romanian Deadlift
        exercise: 'nUwVh7b',
        sets: 3, low: 10, high: 12, rest: 120,
        step: LoadStep.dumbbells,
        alternatives: ['8urJS9b'], // Back Extension (weighted)
      ),
      CoachSlot(
        id: '67n3r98', // Machine (lever) Shoulder Press
        exercise: '67n3r98',
        sets: 2, low: 10, high: 12, rest: 90,
        alternatives: ['3d7wHyd'], // Seated Dumbbell Shoulder Press
      ),
      CoachSlot(
        id: 'plank-hold',
        exercise: 'plank-hold',
        sets: 3, seconds: 30, rest: 60,
        mode: SlotMode.time,
        warmup: false,
        alternatives: ['WW95auq'], // Cable Kneeling Crunch
        altRanges: {'WW95auq': (12, 15)},
        note: 'Ziel 30–45 s. Alternative: Kabel-Crunch 3 × 12–15.',
      ),
      CoachSlot(
        id: 'treadmill-incline-walk',
        exercise: 'treadmill-incline-walk',
        sets: 1, seconds: 35 * 60, rest: 0,
        mode: SlotMode.cardio,
        warmup: false,
        alternatives: ['elliptical', 'cycling'],
        note: 'Steigung 8–12 %, Tempo 4,5–5,5 km/h. '
            'Woche 1–2: 20–25 min, danach 35–40 min. Du kannst dabei noch reden.',
      ),
    ]),
    CoachWorkout(id: 'coach-b', name: 'Training B', slots: [
      CoachSlot(
        id: 'hack-squat-machine',
        exercise: 'hack-squat-machine',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.heavyMachine,
        alternatives: ['yn8yg1r'], // Dumbbell Goblet Squat
      ),
      CoachSlot(
        id: 'fUBheHs', // Cable Seated Row
        exercise: 'fUBheHs',
        sets: 3, low: 8, high: 12, rest: 120,
        alternatives: ['7I6LNUG'], // Machine Seated Row (chest supported)
      ),
      CoachSlot(
        id: 'ns0SIbU', // Dumbbell Incline Bench Press
        exercise: 'ns0SIbU',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.dumbbells,
        alternatives: ['incline-chest-press-machine'],
      ),
      CoachSlot(
        id: 'C5jncD2', // Lying Leg Curl
        exercise: 'C5jncD2',
        sets: 3, low: 10, high: 15, rest: 90,
        alternatives: ['seated-leg-curl'],
      ),
      CoachSlot(
        id: 'goJ6ezq', // Cable Lateral Raise
        exercise: 'goJ6ezq',
        sets: 3, low: 12, high: 15, rest: 60,
        alternatives: ['DsgkuIt'], // Dumbbell Lateral Raise
      ),
      CoachSlot(
        id: '3ZflifB', // Cable Pushdown
        exercise: '3ZflifB',
        sets: 2, low: 10, high: 15, rest: 60,
        supersetWithNext: true,
      ),
      CoachSlot(
        id: 'NbVPDMW', // Dumbbell Biceps Curl
        exercise: 'NbVPDMW',
        sets: 2, low: 10, high: 15, rest: 60,
        step: LoadStep.dumbbells,
        alternatives: ['G08RZcQ'], // Cable Curl
      ),
      CoachSlot(
        id: 'cycling',
        exercise: 'cycling',
        sets: 1, seconds: 35 * 60, rest: 0,
        mode: SlotMode.cardio,
        warmup: false,
        alternatives: ['elliptical', 'rowing', 'stair-climber'],
        note: 'Woche 1–2: 20–25 min, danach 35–40 min, locker. '
            'Rudergerät oder Stairmaster sind härter: dort 10–15 min, den Rest am Rad.',
      ),
    ]),
  ],
);

// --- Phase 2 plans (after 8-12 weeks) ----------------------------------------
//
// C/D keeps three full-body sessions a week, with heavier basics (6-10 reps)
// and new variations. Upper/lower is four sessions in rotation for weeks
// with four workouts. Both rotate like A/B: always the one after the last.

const LoadStep _bar = LoadStep(2.5);

const CoachPlan kCoachPlanCD = CoachPlan(
  id: 'cd',
  cardio: '30 min',
  version: 2,
  name: 'Plan C/D · Ganzkörper',
  blurb: 'Schwerere Grundübungen (6–10 Wdh.) und neue Varianten, weiter 3× pro Woche.',
  workouts: [
    CoachWorkout(id: 'coach-c', name: 'Training C', slots: [
      CoachSlot(
        id: 'NNoHCEA', // Smith Full Squat
        exercise: 'NNoHCEA',
        sets: 3, low: 6, high: 10, rest: 150,
        step: LoadStep.heavyMachine,
        alternatives: ['7zdxRTl'], // Leg Press
      ),
      CoachSlot(
        id: 'EIeI8Vf', // Barbell Bench Press
        exercise: 'EIeI8Vf',
        sets: 3, low: 6, high: 10, rest: 150,
        step: _bar,
        alternatives: ['SpYC0Kp'], // Dumbbell Bench Press
      ),
      CoachSlot(
        id: 'close-grip-lat-pulldown',
        exercise: 'close-grip-lat-pulldown',
        sets: 3, low: 8, high: 12, rest: 120,
        alternatives: ['RVwzP10'], // Cable Pulldown
      ),
      CoachSlot(
        id: 'hip-thrust',
        exercise: 'hip-thrust',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.heavyMachine,
        alternatives: ['CqhoytW'], // Smith Hip Thrust
      ),
      CoachSlot(
        id: 'DsgkuIt', // Dumbbell Lateral Raise
        exercise: 'DsgkuIt',
        sets: 3, low: 12, high: 15, rest: 60,
        step: LoadStep.dumbbells,
        alternatives: ['goJ6ezq'], // Cable Lateral Raise
      ),
      CoachSlot(
        id: 'uWpxD4v', // Hanging Knee Raise
        exercise: 'uWpxD4v',
        sets: 3, low: 10, high: 15, rest: 60,
        warmup: false,
        alternatives: ['WW95auq'], // Cable Kneeling Crunch
        altRanges: {'WW95auq': (12, 15)},
      ),
      CoachSlot(
        id: 'elliptical',
        exercise: 'elliptical',
        sets: 1, seconds: 35 * 60, rest: 0,
        mode: SlotMode.cardio,
        warmup: false,
        alternatives: ['treadmill-incline-walk', 'cycling'],
        note: '35–40 min, zügig: du kannst gerade noch reden.',
      ),
    ]),
    CoachWorkout(id: 'coach-d', name: 'Training D', slots: [
      CoachSlot(
        id: 'wQ2c4XD', // Barbell Romanian Deadlift
        exercise: 'wQ2c4XD',
        sets: 3, low: 6, high: 10, rest: 150,
        step: _bar,
        alternatives: ['nUwVh7b'], // Dumbbell Romanian Deadlift
      ),
      CoachSlot(
        id: '3d7wHyd', // Seated Dumbbell Shoulder Press
        exercise: '3d7wHyd',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.dumbbells,
        alternatives: ['67n3r98'], // Lever Shoulder Press
      ),
      CoachSlot(
        id: 'one-arm-dumbbell-row',
        exercise: 'one-arm-dumbbell-row',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.dumbbells,
        alternatives: ['fUBheHs'], // Cable Seated Row
      ),
      CoachSlot(
        id: 'qx4fgX7', // Dumbbell (Bulgarian) Split Squat
        exercise: 'qx4fgX7',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.dumbbells,
        alternatives: ['smith-machine-bulgarian-split-squat'],
        note: 'Wdh. pro Bein.',
      ),
      CoachSlot(
        id: 'leg-extension',
        exercise: 'leg-extension',
        sets: 2, low: 12, high: 15, rest: 60,
      ),
      CoachSlot(
        id: 'face-pull',
        exercise: 'face-pull',
        sets: 3, low: 12, high: 15, rest: 60,
        alternatives: ['myfUsKf'], // Machine Reverse Fly
      ),
      CoachSlot(
        id: 'slDvUAU', // Dumbbell Hammer Curl
        exercise: 'slDvUAU',
        sets: 2, low: 10, high: 15, rest: 60,
        step: LoadStep.dumbbells,
        supersetWithNext: true,
      ),
      CoachSlot(
        id: '2IxROQ1', // Cable Overhead Triceps Extension (rope)
        exercise: '2IxROQ1',
        sets: 2, low: 10, high: 15, rest: 60,
        alternatives: ['PdmaD0N'], // Dumbbell Overhead Triceps Extension
      ),
      CoachSlot(
        id: 'treadmill-incline-walk',
        exercise: 'treadmill-incline-walk',
        sets: 1, seconds: 30 * 60, rest: 0,
        mode: SlotMode.cardio,
        warmup: false,
        alternatives: ['cycling', 'rowing', 'stair-climber'],
        note: 'Steigung 8–12 %, 30 min (Training D hat eine Übung mehr). '
            'Rudergerät oder Stairmaster sind härter: dort 10–15 min, den Rest am Laufband.',
      ),
    ]),
  ],
);

const CoachPlan kCoachPlanUL = CoachPlan(
  id: 'ul',
  cardio: '25–30 min',
  version: 2,
  name: 'Oberkörper/Unterkörper',
  blurb: '4 Einheiten in Rotation, je Muskel mehr Sätze. Passt, wenn du regelmäßig 4× trainierst.',
  perWeek: 4,
  workouts: [
    CoachWorkout(id: 'coach-o1', name: 'Oberkörper 1', slots: [
      CoachSlot(
        id: 'EIeI8Vf', // Barbell Bench Press
        exercise: 'EIeI8Vf',
        sets: 3, low: 6, high: 10, rest: 150,
        step: _bar,
        alternatives: ['SpYC0Kp'],
      ),
      CoachSlot(
        id: 'fUBheHs', // Cable Seated Row
        exercise: 'fUBheHs',
        sets: 3, low: 8, high: 12, rest: 120,
        alternatives: ['7I6LNUG'],
      ),
      CoachSlot(
        id: '3d7wHyd', // Seated Dumbbell Shoulder Press
        exercise: '3d7wHyd',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.dumbbells,
        alternatives: ['67n3r98'],
      ),
      CoachSlot(
        id: 'wide-grip-lat-pulldown',
        exercise: 'wide-grip-lat-pulldown',
        sets: 3, low: 8, high: 12, rest: 120,
        alternatives: [kLatMachineId],
      ),
      CoachSlot(
        id: 'goJ6ezq', // Cable Lateral Raise
        exercise: 'goJ6ezq',
        sets: 3, low: 12, high: 15, rest: 60,
        alternatives: ['DsgkuIt'],
      ),
      CoachSlot(
        id: '3ZflifB', // Cable Pushdown
        exercise: '3ZflifB',
        sets: 2, low: 10, high: 15, rest: 60,
        supersetWithNext: true,
      ),
      CoachSlot(
        id: 'NbVPDMW', // Dumbbell Biceps Curl
        exercise: 'NbVPDMW',
        sets: 2, low: 10, high: 15, rest: 60,
        step: LoadStep.dumbbells,
        alternatives: ['G08RZcQ'],
      ),
      CoachSlot(
        id: 'treadmill-incline-walk',
        exercise: 'treadmill-incline-walk',
        sets: 1, seconds: 30 * 60, rest: 0,
        mode: SlotMode.cardio,
        warmup: false,
        alternatives: ['elliptical', 'cycling'],
        note: 'Steigung 8–12 %, Tempo 4,5–5,5 km/h, 30 min.',
      ),
    ]),
    CoachWorkout(id: 'coach-u1', name: 'Unterkörper 1', slots: [
      CoachSlot(
        id: 'NNoHCEA', // Smith Full Squat
        exercise: 'NNoHCEA',
        sets: 3, low: 6, high: 10, rest: 150,
        step: LoadStep.heavyMachine,
        alternatives: ['hack-squat-machine'],
      ),
      CoachSlot(
        id: 'nUwVh7b', // Dumbbell Romanian Deadlift
        exercise: 'nUwVh7b',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.dumbbells,
        alternatives: ['wQ2c4XD'],
      ),
      CoachSlot(
        id: '7zdxRTl', // Leg Press
        exercise: '7zdxRTl',
        sets: 3, low: 10, high: 15, rest: 120,
        step: LoadStep.heavyMachine,
        alternatives: ['yn8yg1r'],
      ),
      CoachSlot(
        id: 'C5jncD2', // Lying Leg Curl
        exercise: 'C5jncD2',
        sets: 3, low: 10, high: 15, rest: 90,
        alternatives: ['seated-leg-curl'],
      ),
      CoachSlot(
        id: 'ykUOVze', // Lever Standing Calf Raise
        exercise: 'ykUOVze',
        sets: 3, low: 12, high: 15, rest: 60,
        alternatives: ['IeDEXTe'],
      ),
      CoachSlot(
        id: 'plank-hold',
        exercise: 'plank-hold',
        sets: 3, seconds: 45, rest: 60,
        mode: SlotMode.time,
        warmup: false,
        alternatives: ['WW95auq'],
        altRanges: {'WW95auq': (12, 15)},
      ),
      CoachSlot(
        id: 'cycling',
        exercise: 'cycling',
        sets: 1, seconds: 25 * 60, rest: 0,
        mode: SlotMode.cardio,
        warmup: false,
        alternatives: ['elliptical', 'rowing'],
        note: '5 min einrollen, dann 10 × (30 s schnell, 60 s locker), 5 min ausrollen.',
      ),
    ]),
    CoachWorkout(id: 'coach-o2', name: 'Oberkörper 2', slots: [
      CoachSlot(
        id: 'ns0SIbU', // Dumbbell Incline Bench Press
        exercise: 'ns0SIbU',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.dumbbells,
        alternatives: ['incline-chest-press-machine'],
      ),
      CoachSlot(
        id: 'close-grip-lat-pulldown',
        exercise: 'close-grip-lat-pulldown',
        sets: 3, low: 8, high: 12, rest: 120,
        alternatives: ['RVwzP10'],
      ),
      CoachSlot(
        id: 'WbNq5Xu', // Machine Chest Press
        exercise: 'WbNq5Xu',
        sets: 3, low: 10, high: 12, rest: 90,
        alternatives: ['trqKQv2'],
      ),
      CoachSlot(
        id: '7I6LNUG', // Machine Seated Row
        exercise: '7I6LNUG',
        sets: 3, low: 10, high: 12, rest: 90,
        alternatives: ['aaXr7ld'],
      ),
      CoachSlot(
        id: 'face-pull',
        exercise: 'face-pull',
        sets: 3, low: 12, high: 15, rest: 60,
        alternatives: ['myfUsKf'],
      ),
      CoachSlot(
        id: 'slDvUAU', // Dumbbell Hammer Curl
        exercise: 'slDvUAU',
        sets: 2, low: 10, high: 15, rest: 60,
        step: LoadStep.dumbbells,
        supersetWithNext: true,
      ),
      CoachSlot(
        id: '2IxROQ1', // Cable Overhead Triceps Extension (rope)
        exercise: '2IxROQ1',
        sets: 2, low: 10, high: 15, rest: 60,
        alternatives: ['PdmaD0N'],
      ),
      CoachSlot(
        id: 'elliptical',
        exercise: 'elliptical',
        sets: 1, seconds: 30 * 60, rest: 0,
        mode: SlotMode.cardio,
        warmup: false,
        alternatives: ['stair-climber', 'rowing', 'cycling'],
        note: '30 min locker bis zügig. Stairmaster oder Rudergerät: 10–15 min, den Rest am Crosstrainer.',
      ),
    ]),
    CoachWorkout(id: 'coach-u2', name: 'Unterkörper 2', slots: [
      CoachSlot(
        id: 'hack-squat-machine',
        exercise: 'hack-squat-machine',
        sets: 3, low: 8, high: 12, rest: 150,
        step: LoadStep.heavyMachine,
        alternatives: ['7zdxRTl'],
      ),
      CoachSlot(
        id: 'hip-thrust',
        exercise: 'hip-thrust',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.heavyMachine,
        alternatives: ['CqhoytW'],
      ),
      CoachSlot(
        id: 'qx4fgX7', // Dumbbell (Bulgarian) Split Squat
        exercise: 'qx4fgX7',
        sets: 3, low: 8, high: 12, rest: 120,
        step: LoadStep.dumbbells,
        alternatives: ['smith-machine-bulgarian-split-squat'],
        note: 'Wdh. pro Bein.',
      ),
      CoachSlot(
        id: 'seated-leg-curl',
        exercise: 'seated-leg-curl',
        sets: 3, low: 10, high: 15, rest: 90,
        alternatives: ['C5jncD2'],
      ),
      CoachSlot(
        id: 'IeDEXTe', // Leg Press Calf Raise
        exercise: 'IeDEXTe',
        sets: 3, low: 12, high: 15, rest: 60,
        alternatives: ['ykUOVze'],
      ),
      CoachSlot(
        id: 'WW95auq', // Cable Kneeling Crunch
        exercise: 'WW95auq',
        sets: 3, low: 12, high: 15, rest: 60,
        warmup: false,
        alternatives: ['uWpxD4v'],
      ),
      CoachSlot(
        id: 'cycling',
        exercise: 'cycling',
        sets: 1, seconds: 30 * 60, rest: 0,
        mode: SlotMode.cardio,
        warmup: false,
        alternatives: ['elliptical', 'treadmill-incline-walk'],
        note: '30 min locker, die Beine sind vom Training schon müde.',
      ),
    ]),
  ],
);

/// Every plan the coach offers, first = the start plan.
const List<CoachPlan> kCoachPlans = [kCoachPlanAB, kCoachPlanCD, kCoachPlanUL];

CoachPlan coachPlanById(String id) => kCoachPlans.firstWhere((p) => p.id == id, orElse: () => kCoachPlanAB);

/// Weeks on a plan before the coach suggests the next one (briefing: 8-12).
const int kPlanSwitchWeeks = 9;


/// Rep range for [exerciseId] anywhere in [plan], alternatives included.
(int, int)? rangeOf(CoachPlan plan, String exerciseId) {
  for (final s in plan.slots) {
    if (s.mode != SlotMode.weight && !s.altRanges.containsKey(exerciseId)) continue;
    if (s.altRanges[exerciseId] case final r?) return r;
    if (s.exercise == exerciseId || s.alternatives.contains(exerciseId)) return (s.low, s.high);
  }
  return null;
}

/// Load step for [exerciseId] anywhere in [plan]. Alternatives use their own
/// equipment: dumbbell alternatives step by the next dumbbell.
LoadStep? stepOf(CoachPlan plan, String exerciseId, {String? equipment}) {
  for (final s in plan.slots) {
    if (s.exercise == exerciseId) return s.step;
    if (s.alternatives.contains(exerciseId)) {
      if (equipment == 'Dumbbell') return LoadStep.dumbbells;
      return LoadStep.machine;
    }
  }
  return null;
}

// --- Gym ---------------------------------------------------------------------

const String kJohnReedPlaceName = 'John Reed Graz';

/// Dumbbells 2-50 kg in 2 kg steps. Editable in Places if the rack differs.
final List<double> kJohnReedDumbbells = [for (var kg = 2.0; kg <= 50; kg += 2) kg];
