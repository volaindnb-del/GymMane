import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/coach/coach_plan.dart';
import 'package:gymmane/coach/coach_rules.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/progression.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
    fit.startCountdown = false;
    fit.ensureCoachPlan();
  });

  DateTime ago(int days, [int hour = 18]) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day - days, hour);
  }

  void logged(String id, int days, List<LoggedSet> sets, {String routine = 'coach-a'}) =>
      fit.sessions.add(LoggedSession(ago(days), 3600, [LoggedExercise(id, id, 'quads', sets)], routineId: routine));

  List<LoggedSet> at(double kg, List<int> reps, {double? rpe}) =>
      [for (final r in reps) LoggedSet(r, kg, rpe: rpe)];

  Routine routine(String id) => fit.routines.firstWhere((r) => r.id == id);

  List<SessionSet> working(int exIdx) =>
      fit.session!.exercises[exIdx].sets.where((s) => s.kind != SetKind.warmup).toList();

  group('plan install', () {
    test('creates A and B with sets, rest, alternatives and notes', () {
      final a = routine('coach-a'), b = routine('coach-b');
      expect(a.name, 'Training A');
      expect(a.exerciseIds.length, 7);
      expect(b.exerciseIds.length, 8);
      expect(a.rest['7zdxRTl'], 120);
      expect(a.alts['7zdxRTl'], ['yn8yg1r']);
      expect(a.alts['wide-grip-lat-pulldown'], [kLatMachineId]);
      expect(a.exerciseNotes['treadmill-incline-walk'], contains('8–12 %'));
      expect(b.chained, contains('3ZflifB'));
      final legPress = a.plan['7zdxRTl']!;
      expect(legPress.first.kind, SetKind.warmup);
      expect(legPress.where((p) => p.kind != SetKind.warmup).length, 3);
      expect(legPress.last.repsLabel, '8-12');
    });

    test('rotation A/B, John Reed place, progression rules', () {
      expect(fit.rotating, isTrue);
      expect(fit.rotationIds, ['coach-a', 'coach-b']);
      expect(fit.coachNextRoutine?.id, 'coach-a');
      expect(fit.activePlace?.name, kJohnReedPlaceName);
      expect(fit.activePlace!.dumbbells, contains(22.0));
      final rule = fit.progressRule('7zdxRTl');
      expect(rule.kind, ProgressKind.double);
      expect((rule.low, rule.high), (8, 12));
      expect(fit.progressStep['7zdxRTl'], 5);
      expect(fit.progressStep['WbNq5Xu'], 2.5);
      expect(fit.holdStep['plank-hold'], 5);
      expect(fit.exerciseById(kLatMachineId)?.name, 'Latzug-Maschine');
      expect(fit.deloadEvery, 10);
      expect(fit.usesRir, isTrue);
    });

    test('runs once per plan version and keeps history', () {
      logged('7zdxRTl', 3, at(100, [10, 10, 10]));
      fit.ensureCoachPlan();
      fit.coachPlanVersion = 0;
      fit.ensureCoachPlan();
      expect(fit.routines.where((r) => r.id == 'coach-a').length, 1);
      expect(fit.places.where((p) => p.name == kJohnReedPlaceName).length, 1);
      expect(fit.sessions.length, 1);
    });

    test('survives a save and reload', () {
      fit.persistNow();
      fit.coachPlanVersion = 0;
      fit.loadFromStore();
      expect(fit.coachPlanVersion, kCoachPlanAB.version);
      expect(fit.coachActive, isTrue);
    });
  });

  group('rotation', () {
    void train(String id) {
      fit.startRoutine(routine(id));
      fit.toggleSet(0, 0);
      fit.finishSession();
      fit.saveAndExit();
    }

    test('always the opposite of the last finished workout, whatever the weekday', () {
      expect(fit.coachNextRoutine?.id, 'coach-a');
      train('coach-a');
      expect(fit.coachNextRoutine?.id, 'coach-b');
      train('coach-b');
      expect(fit.coachNextRoutine?.id, 'coach-a');
      train('coach-a');
      expect(fit.coachNextRoutine?.id, 'coach-b');
    });
  });

  group('double progression', () {
    test('rule 3: below the top, same weight and one more rep', () {
      logged('7zdxRTl', 3, at(100, [10, 10, 10]));
      final next = fit.nextTarget('7zdxRTl')!;
      expect(next.weightKg, 100);
      expect(next.perSet, [11, 11, 11]);
      final text = fit.coachLastAndGoal('7zdxRTl');
      expect(text.last, '3 × 10 mit 100 kg');
      expect(text.goal, '3 × 11 mit 100 kg');
    });

    test('rule 2 and 5: all sets at the top, +5 kg on the leg press, back to 8', () {
      logged('7zdxRTl', 3, at(100, [12, 12, 12]));
      final next = fit.nextTarget('7zdxRTl')!;
      expect(next.weightKg, 105);
      expect(next.reps, 8);
    });

    test('rule 5: +2.5 kg on machines', () {
      logged('WbNq5Xu', 3, at(40, [12, 12, 12]));
      expect(fit.nextTarget('WbNq5Xu')!.weightKg, 42.5);
    });

    test('rule 5: dumbbells go to the next dumbbell in the rack', () {
      logged('ns0SIbU', 3, at(20, [12, 12, 12]));
      expect(fit.nextTarget('ns0SIbU')!.weightKg, 22);
    });

    test('rule 6: everything easy at the top means two steps', () {
      logged('7zdxRTl', 3, at(100, [12, 12, 12], rpe: kEffortRpe[Effort.easy]));
      final next = fit.nextTarget('7zdxRTl')!;
      expect(next.weightKg, 110);
      expect(fit.nextWhy('7zdxRTl'), contains('zwei Stufen'));
      logged('ns0SIbU', 2, at(20, [12, 12, 12], rpe: kEffortRpe[Effort.easy]));
      expect(fit.nextTarget('ns0SIbU')!.weightKg, 24);
    });

    test('rule 6: one set that was only "ok" keeps a single step', () {
      logged('7zdxRTl', 3, [
        ...at(100, [12, 12], rpe: kEffortRpe[Effort.easy]),
        LoggedSet(12, 100, rpe: kEffortRpe[Effort.ok]),
      ]);
      expect(fit.nextTarget('7zdxRTl')!.weightKg, 105);
    });

    test('rule 4: twice under the lower bound lowers the weight about 10 %', () {
      logged('7zdxRTl', 6, at(100, [7, 6, 6]));
      logged('7zdxRTl', 3, at(100, [7, 7, 6]));
      final next = fit.nextTarget('7zdxRTl')!;
      expect(next.deload, isTrue);
      expect(next.weightKg, 90);
      expect(next.reps, 8);
      expect(fit.nextWhy('7zdxRTl'), contains('2× unter 8'));
    });

    test('rule 4: once under is not enough', () {
      logged('7zdxRTl', 6, at(100, [9, 8, 8]));
      logged('7zdxRTl', 3, at(100, [7, 7, 6]));
      final next = fit.nextTarget('7zdxRTl')!;
      expect(next.deload, isFalse);
      expect(next.weightKg, 100);
    });

    test('exercises outside the plan keep GymMane behaviour', () {
      final bench = fit.matchExerciseByName('Bench Press')!.id;
      expect(kCoachPlanAB.exerciseIds.contains(bench), isFalse);
      fit.progressStep[bench] = 2.5;
      fit.sessions.add(LoggedSession(ago(3), 1200, [LoggedExercise(bench, bench, 'chest', at(80, [5, 5, 5], rpe: 6))]));
      expect(fit.nextTarget(bench)!.weightKg, 82.5);
    });
  });

  group('session start', () {
    test('week 1: no history asks for a start weight', () {
      fit.startRoutine(routine('coach-a'));
      final legPress = fit.session!.exercises.first;
      expect(legPress.id, '7zdxRTl');
      expect(fit.coachNeedsStartWeight(legPress), isTrue);
      expect(working(0).every((s) => s.weight == 0 && s.reps == 8), isTrue);
      fit.coachSetStartWeight(0, 100);
      expect(working(0).every((s) => s.weight == 100), isTrue);
      expect(legPress.sets.first.kind, SetKind.warmup);
      expect(legPress.sets.first.weight, 50);
      expect(fit.coachNeedsStartWeight(legPress), isFalse);
      fit.saveAndExit();
    });

    test('with history the sets are prefilled with the suggestion', () {
      logged('7zdxRTl', 3, at(100, [10, 10, 10]));
      fit.startRoutine(routine('coach-a'));
      expect(working(0).map((s) => (s.weight, s.reps)).toList(), [(100.0, 11), (100.0, 11), (100.0, 11)]);
      expect(fit.session!.exercises.first.sets.first.weight, 50);
      expect(fit.session!.deload, isFalse);
      fit.saveAndExit();
    });

    test('more than 7 days off: this session is 10 % lighter and does not count for progression', () {
      logged('7zdxRTl', 10, at(100, [10, 10, 10]));
      fit.startRoutine(routine('coach-a'));
      expect(working(0).every((s) => s.weight == 90), isTrue);
      expect(fit.session!.deload, isTrue);
      expect(fit.coachComebackSession, isTrue);
      fit.saveAndExit();
    });

    test('"machine taken" swaps to the alternative and back', () {
      logged('7zdxRTl', 3, at(100, [10, 10, 10]));
      fit.startRoutine(routine('coach-a'));
      final alt = fit.coachBusyAlternative(0)!;
      expect(alt.id, 'yn8yg1r');
      fit.swapSessionExercise(0, alt.id);
      expect(fit.session!.exercises.first.id, 'yn8yg1r');
      expect(fit.session!.exercises.first.sets.first.kind, SetKind.warmup);
      expect(fit.coachBusyAlternative(0)?.id, '7zdxRTl');
      fit.swapSessionExercise(0, '7zdxRTl');
      final back = fit.session!.exercises.first;
      expect(back.id, '7zdxRTl');
      expect(back.sets.where((s) => s.kind == SetKind.warmup).length, 1);
      expect(back.sets.where((s) => s.kind != SetKind.warmup).length, 3);
      fit.saveAndExit();
    });

    test('effort taps are stored as RIR', () {
      fit.startRoutine(routine('coach-a'));
      fit.coachSetStartWeight(0, 100);
      fit.toggleSet(0, 1);
      fit.coachSetEffort(0, 1, Effort.easy);
      expect(fit.session!.exercises.first.sets[1].rpe, 6);
      fit.saveAndExit();
    });
  });

  group('after the workout', () {
    test('lists what goes up next time', () {
      logged('7zdxRTl', 0, at(100, [12, 12, 12]));
      final lines = fit.coachNextTime(fit.sessions.last);
      expect(lines.single.up, isTrue);
      expect(lines.single.text, contains('105 kg'));
    });
  });
}
