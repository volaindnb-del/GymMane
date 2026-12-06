import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/coach/coach_plan.dart';
import 'package:gymmane/coach/coach_rules.dart';
import 'package:gymmane/models/workout.dart';

List<LoggedSet> sets(List<int> reps, [double kg = 40, double? rpe]) =>
    [for (final r in reps) LoggedSet(r, kg, rpe: rpe)];

void main() {
  group('underRange', () {
    test('one short set out of three is normal fatigue', () {
      expect(underRange(sets([9, 8, 7]), 8), isFalse);
    });
    test('two short sets out of three count as under the range', () {
      expect(underRange(sets([8, 7, 6]), 8), isTrue);
    });
    test('warm-up sets are ignored', () {
      final s = [LoggedSet(5, 20, kind: SetKind.warmup), ...sets([8, 8, 7])];
      expect(underRange(s, 8), isFalse);
    });
    test('no sets means not under', () {
      expect(underRange(const [], 8), isFalse);
    });
  });

  group('underRangeTwice (rule 4)', () {
    test('two sessions under the range at the same weight', () {
      expect(
          underRangeTwice([
            (weight: 40, sets: sets([7, 6, 6])),
            (weight: 40, sets: sets([7, 7, 6])),
          ], 8),
          isTrue);
    });
    test('only one session under is not enough', () {
      expect(
          underRangeTwice([
            (weight: 40, sets: sets([7, 6, 6])),
            (weight: 40, sets: sets([9, 8, 8])),
          ], 8),
          isFalse);
    });
    test('a weight change in between resets the count', () {
      expect(
          underRangeTwice([
            (weight: 42.5, sets: sets([7, 6, 6], 42.5)),
            (weight: 40, sets: sets([7, 6, 6])),
          ], 8),
          isFalse);
    });
    test('needs two sessions', () {
      expect(underRangeTwice([(weight: 40, sets: sets([5, 5, 5]))], 8), isFalse);
    });
  });

  group('effort', () {
    test('taps map to RIR 4, 2 and 0', () {
      expect(10 - kEffortRpe[Effort.easy]!, 4);
      expect(10 - kEffortRpe[Effort.ok]!, 2);
      expect(10 - kEffortRpe[Effort.hard]!, 0);
    });
    test('reading RPE back', () {
      expect(effortOf(6), Effort.easy);
      expect(effortOf(8), Effort.ok);
      expect(effortOf(10), Effort.hard);
      expect(effortOf(null), isNull);
    });
    test('allEasy needs every working set tapped easy', () {
      expect(allEasy(sets([12, 12, 12], 40, 6)), isTrue);
      expect(allEasy([...sets([12, 12], 40, 6), LoggedSet(12, 40, rpe: 8)]), isFalse);
      expect(allEasy([...sets([12, 12], 40, 6), LoggedSet(12, 40)]), isFalse);
    });
    test('allAtTop', () {
      expect(allAtTop(sets([12, 12, 12]), 12), isTrue);
      expect(allAtTop(sets([12, 12, 11]), 12), isFalse);
    });
  });

  group('lowerBy', () {
    test('10 % snapped to the grid', () {
      expect(lowerBy(100, 10, 2.5), 90);
      expect(lowerBy(42.5, 10, 2.5), 37.5);
    });
    test('always at least one step lower', () {
      expect(lowerBy(5, 10, 2.5), 2.5);
    });
    test('never below zero', () {
      expect(lowerBy(2, 10, 2.5), 0);
      expect(lowerBy(0, 10, 2.5), 0);
    });
  });

  group('coach weeks', () {
    final start = DateTime(2026, 12, 7, 18);
    test('week 1 is the first seven days', () {
      expect(coachWeek(start, DateTime(2026, 12, 7, 20)), 1);
      expect(coachWeek(start, DateTime(2026, 12, 13, 9)), 1);
      expect(isCalibrationWeek(start, DateTime(2026, 12, 13)), isTrue);
    });
    test('week 2 starts on day 8', () {
      expect(coachWeek(start, DateTime(2026, 12, 14, 9)), 2);
      expect(isCalibrationWeek(start, DateTime(2026, 12, 14)), isFalse);
    });
    test('no coach workout yet is week 1', () {
      expect(coachWeek(null, DateTime(2026, 12, 14)), 1);
    });
  });

  group('todaySituation', () {
    final now = DateTime(2026, 12, 20, 17);
    Situation at(DateTime? last,
            {bool today = false, bool deload = false, DateTime? first}) =>
        todaySituation(
          lastWorkout: last,
          now: now,
          trainedToday: today,
          deloadWeek: deload,
          firstCoachDay: first ?? DateTime(2026, 11, 1),
        );

    test('first time', () => expect(at(null), Situation.firstTime));
    test('done today wins', () => expect(at(DateTime(2026, 12, 20, 9), today: true), Situation.doneToday));
    test('less than 24 h: rather cardio', () => expect(at(DateTime(2026, 12, 19, 19)), Situation.tooSoon));
    test('exactly 24 h is fine', () => expect(at(DateTime(2026, 12, 19, 17)), Situation.ready));
    test('more than 7 days: comeback', () => expect(at(DateTime(2026, 12, 12, 18)), Situation.comeback));
    test('7 days is not yet a comeback', () => expect(at(DateTime(2026, 12, 13, 18)), Situation.ready));
    test('deload week', () => expect(at(DateTime(2026, 12, 18), deload: true), Situation.deloadWeek));
    test('calibration week',
        () => expect(at(DateTime(2026, 12, 18), first: DateTime(2026, 12, 16)), Situation.calibration));
  });

  group('plan data', () {
    test('A and B alternate and every slot has sets', () {
      expect(kCoachPlanAB.workouts.map((w) => w.id), ['coach-a', 'coach-b']);
      for (final s in kCoachPlanAB.slots) {
        expect(s.sets, greaterThan(0), reason: s.id);
        if (s.mode == SlotMode.weight) expect(s.high, greaterThan(s.low), reason: s.id);
      }
    });
    test('rep ranges from the briefing', () {
      expect(rangeOf(kCoachPlanAB, '7zdxRTl'), (8, 12));
      expect(rangeOf(kCoachPlanAB, 'nUwVh7b'), (10, 12));
      expect(rangeOf(kCoachPlanAB, 'goJ6ezq'), (12, 15));
      expect(rangeOf(kCoachPlanAB, 'WW95auq'), (12, 15));
      expect(rangeOf(kCoachPlanAB, 'plank-hold'), isNull);
      expect(rangeOf(kCoachPlanAB, 'treadmill-incline-walk'), isNull);
    });
    test('load steps from the briefing', () {
      expect(stepOf(kCoachPlanAB, '7zdxRTl')!.kg, 5);
      expect(stepOf(kCoachPlanAB, 'hack-squat-machine')!.kg, 5);
      expect(stepOf(kCoachPlanAB, 'WbNq5Xu')!.kg, 2.5);
      expect(stepOf(kCoachPlanAB, 'ns0SIbU')!.dumbbell, isTrue);
      expect(stepOf(kCoachPlanAB, 'yn8yg1r', equipment: 'Dumbbell')!.dumbbell, isTrue);
    });
    test('repsPattern', () {
      expect(repsPattern([10, 10, 10]), '3 × 10');
      expect(repsPattern([11, 10, 10]), '11/10/10');
      expect(repsPattern([]), '');
    });
  });
}
