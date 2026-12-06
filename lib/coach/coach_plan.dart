// Coach training plans as plain data.
//
// A plan is a list of workouts that rotate (A, B, A, B ...). Each slot has a
// main exercise, its rep range, rest, a load step for progression and
// alternatives for when the machine is taken. Exercise ids are GymMane
// catalogue ids, plus coach custom exercises defined below.
//
// To add a plan C later: add a CoachWorkout to a new CoachPlan and bump
// [CoachPlan.version] so installed apps pick up the change.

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
}

class CoachPlan {
  const CoachPlan({required this.id, required this.version, required this.workouts});
  final String id;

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
  version: 1,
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
        sets: 1, seconds: 15 * 60, rest: 0,
        mode: SlotMode.cardio,
        warmup: false,
        alternatives: ['elliptical'],
        note: 'Steigung 8–12 %, Tempo 4,5–5,5 km/h, 15–20 min.',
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
        id: 'stair-climber',
        exercise: 'stair-climber',
        sets: 1, seconds: 10 * 60, rest: 0,
        mode: SlotMode.cardio,
        warmup: false,
        alternatives: ['rowing', 'cycling'],
        note: 'Stairmaster oder Rudergerät 10–15 min. Rad: 30 s schnell / 60 s locker.',
      ),
    ]),
  ],
);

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
