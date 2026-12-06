// COACH: coach behaviour that needs GymMane's state.
//
// This file is a `part` of fit_state.dart so it can see GymMane's private
// helpers. CoachState is mixed in last, which lets it wrap upstream methods
// with `super` calls instead of editing them. The decisions themselves live in
// coach_rules.dart as pure, tested functions.

part of '../state/fit_state.dart';

enum _CoachMove { none, doubleUp, underTwice }

mixin CoachState
    on FitCore,
        ToolsState,
        LibraryState,
        SettingsState,
        PlacesState,
        StatsState,
        MomentsState,
        RoutinesState,
        NutritionState,
        WorkoutState {
  /// Coach mode: guided A/B plan, Today screen and coach hints. On by default.
  bool coachMode = true;

  /// Version of the plan last written into GymMane's routines; 0 = never.
  int coachPlanVersion = 0;

  CoachPlan get coachPlan => kCoachPlanAB;

  /// The plan is installed and coach mode is on.
  bool get coachActive => coachMode && coachPlanVersion > 0;

  // --- Persistence ----------------------------------------------------------

  void _loadCoach(Object? raw) {
    final j = raw is Map ? raw : const {};
    coachMode = j['on'] as bool? ?? true;
    coachPlanVersion = (j['plan'] as num?)?.toInt() ?? 0;
  }

  Map<String, dynamic> get _coachJson => {'on': coachMode, 'plan': coachPlanVersion};

  void _resetCoach() {
    coachMode = true;
    coachPlanVersion = 0;
  }

  void setCoachMode(bool on) {
    if (coachMode == on) return;
    coachMode = on;
    if (on) ensureCoachPlan();
    _persist();
    notifyListeners();
  }

  // --- Plan install ---------------------------------------------------------

  /// Writes the plan into GymMane's routines, rotation, progression rules and
  /// the John Reed place. Runs once per plan version and never touches the
  /// training history.
  void ensureCoachPlan() {
    if (!coachMode || coachPlanVersion >= coachPlan.version) return;
    _installCoachPlan(coachPlan);
    coachPlanVersion = coachPlan.version;
    _planChanged();
  }

  bool isCoachRoutine(String? id) => id != null && coachPlan.workouts.any((w) => w.id == id);

  bool _coachTracks(String exerciseId) => coachActive && coachPlan.exerciseIds.contains(exerciseId);

  void _installCoachPlan(CoachPlan plan) {
    for (final ex in kCoachCustomExercises) {
      customExercises.removeWhere((e) => e.id == ex.id);
      customExercises.add(ex);
    }

    for (final w in plan.workouts) {
      final r = Routine(
        w.id,
        w.name,
        [for (final s in w.slots) s.id],
        sets: {for (final s in w.slots) s.id: s.sets},
        plan: {for (final s in w.slots) s.id: _coachPlanned(s)},
        rest: {for (final s in w.slots) if (s.rest > 0) s.id: s.rest},
        alts: {for (final s in w.slots) if (s.alternatives.isNotEmpty) s.id: [...s.alternatives]},
        exerciseNotes: {for (final s in w.slots) if (s.note.isNotEmpty) s.id: s.note},
        chained: {for (final s in w.slots) if (s.supersetWithNext) s.id},
        group: 'Coach',
      );
      final i = routines.indexWhere((x) => x.id == w.id);
      if (i >= 0) {
        routines[i] = r;
      } else {
        routines.add(r);
      }
    }

    for (final s in plan.slots) {
      for (final id in [s.exercise, ...s.alternatives]) {
        final ex = exerciseById(id);
        if (ex == null) continue;
        final range = rangeOf(plan, id);
        if (range != null) {
          progressRules[id] = const ProgressRule().copyWith(
            kind: ProgressKind.double,
            low: range.$1,
            high: range.$2,
            sets: s.sets,
            fails: 3,
            deloadPct: 10,
          );
          progressStep[id] = (stepOf(plan, id, equipment: ex.equipment) ?? LoadStep.machine).kg;
        } else if (s.mode == SlotMode.time && id == s.exercise) {
          holdStep[id] = 5;
        }
      }
    }

    if (!places.any((p) => p.name == kJohnReedPlaceName)) {
      const id = 'coach-johnreed';
      places.add(GymPlace(
        id: id,
        name: kJohnReedPlaceName,
        equipment: {...kEquipment},
        dumbbells: kJohnReedDumbbells,
      ));
      activePlaceId = id;
    }

    rotation = true;
    rotationIds
      ..clear()
      ..addAll([for (final w in plan.workouts) w.id]);
    final last = _lastCoachSession();
    final at = last == null ? -1 : rotationIds.indexOf(last.routineId!);
    rotationNextId = rotationIds[(at + 1) % rotationIds.length];
    rotationRestDay = null;

    if (deloadEvery == 0) {
      deloadEvery = 10;
      deloadFrom = DateTime.now();
    }
    logRpe = true;
    effortScale = 'rir';
  }

  List<PlannedSet> _coachPlanned(CoachSlot s) => switch (s.mode) {
        SlotMode.weight => [
            if (s.warmup) const PlannedSet(kind: SetKind.warmup),
            for (var i = 0; i < s.sets; i++) PlannedSet(reps: s.low, repsMax: s.high),
          ],
        SlotMode.time => [for (var i = 0; i < s.sets; i++) PlannedSet(sec: s.seconds)],
        SlotMode.cardio => [PlannedSet(sec: s.seconds)],
      };

  // --- History helpers -------------------------------------------------------

  LoggedSession? _lastCoachSession() {
    LoggedSession? last;
    for (final s in sessions) {
      if (!isCoachRoutine(s.routineId)) continue;
      if (last == null || s.date.isAfter(last.date)) last = s;
    }
    return last;
  }

  /// End time of the most recent logged workout, any kind.
  DateTime? get lastWorkoutAt {
    DateTime? last;
    for (final s in sessions) {
      if (last == null || s.date.isAfter(last)) last = s.date;
    }
    return last;
  }

  /// Day of the first coach workout; week 1 counts from here.
  DateTime? get coachFirstDay {
    DateTime? first;
    for (final s in sessions) {
      if (!isCoachRoutine(s.routineId)) continue;
      if (first == null || s.day.isBefore(first)) first = s.day;
    }
    return first;
  }

  int get coachWeekNow => coachWeek(coachFirstDay, DateTime.now());

  bool get coachCalibrating => isCalibrationWeek(coachFirstDay, DateTime.now());

  /// The workout that is due next (A or B), whatever the weekday.
  Routine? get coachNextRoutine {
    if (!coachActive) return null;
    final r = rotationUpcoming;
    return isCoachRoutine(r?.id) ? r : routineById(coachPlan.workouts.first.id);
  }

  Situation get coachSituation => todaySituation(
        lastWorkout: lastWorkoutAt,
        now: DateTime.now(),
        trainedToday: trainedToday,
        deloadWeek: deloadWeek,
        firstCoachDay: coachFirstDay,
      );

  // --- Progression (briefing 4.3) --------------------------------------------

  _CoachMove _coachMoveFor(String id, NextMove move) {
    if (!_coachTracks(id) || modeOf(id).isNotEmpty || isRepsOnly(id)) return _CoachMove.none;
    final rule = progressRule(id);
    if (rule.kind != ProgressKind.double) return _CoachMove.none;
    final last = lastSetsFor(id).where((l) => l.counts).toList();
    if (last.isEmpty) return _CoachMove.none;
    // Rule 6: every set at the top and tapped "easy": two steps up.
    if (move == NextMove.up && allEasy(last)) return _CoachMove.doubleUp;
    // Rule 4: two sessions in a row under the lower bound: about -10 %.
    if (move != NextMove.up && move != NextMove.deload) {
      final h = progressHistory(id).take(2);
      final hist = [for (final e in h) (weight: headlineWeight(e.ex), sets: e.ex.workingSets)];
      if (underRangeTwice(hist, rule.low)) return _CoachMove.underTwice;
    }
    return _CoachMove.none;
  }

  double _coachStepUp(String id, double w) {
    if (stackFor(id) != null) return snapToStack(id, w, dir: 1);
    return w + (progressStep[id] ?? fromDisplayWeight(weightStep));
  }

  @override
  ({List<SessionSet> sets, double weightKg, int reps, NextMove move})? _nextPlan(String id, [int nth = 0]) {
    final plan = super._nextPlan(id, nth);
    if (plan == null) return null;
    switch (_coachMoveFor(id, plan.move)) {
      case _CoachMove.none:
        return plan;
      case _CoachMove.doubleUp:
        final w = _coachStepUp(id, plan.weightKg);
        if (w <= plan.weightKg + 0.001) return plan;
        return (
          sets: [for (final s in plan.sets) SessionSet(s.reps, w, false)],
          weightKg: w,
          reps: plan.reps,
          move: NextMove.up,
        );
      case _CoachMove.underTwice:
        final low = progressRule(id).low;
        return (
          sets: [for (final s in plan.sets) SessionSet(low, deloadWeight(id, s.weight), false)],
          weightKg: deloadWeight(id, plan.weightKg),
          reps: low,
          move: NextMove.deload,
        );
    }
  }

  @override
  String? nextWhy(String id) {
    final target = nextTarget(id);
    if (target != null) {
      switch (_coachMoveFor(id, super._nextPlan(id)?.move ?? NextMove.hold)) {
        case _CoachMove.doubleUp:
          return CoachText.whyDoubleUp;
        case _CoachMove.underTwice:
          return CoachText.whyUnderTwice(progressRule(id).low);
        case _CoachMove.none:
          break;
      }
    }
    return super.nextWhy(id);
  }

  // --- Session start: calibration and comeback --------------------------------

  @override
  void startRoutine(Routine r, {DateTime? on}) {
    final before = session;
    final lastBefore = lastWorkoutAt;
    super.startRoutine(r, on: on);
    final s = session;
    if (!coachActive || s == null || identical(s, before) || s.manual || !isCoachRoutine(s.routineId)) return;
    for (final e in s.exercises) {
      _coachCalibrate(e);
    }
    if (!s.deload && isComeback(lastBefore, DateTime.now())) _coachComeback(s);
    persistNow();
    notifyListeners();
  }

  @override
  void swapSessionExercise(int exIdx, String toId) {
    super.swapSessionExercise(exIdx, toId);
    final s = session;
    if (!coachActive || s == null || !isCoachRoutine(s.routineId)) return;
    for (final e in s.exercises) {
      if (e.id != toId || e.sets.any((st) => st.done)) continue;
      _coachCalibrate(e);
      _coachOneWarmup(e);
    }
    persistNow();
    notifyListeners();
  }

  /// Briefing: one light set at 50 % before each exercise. Swapped exercises
  /// have no planned sets, so add it here (GymMane's own ramp has 3 sets).
  void _coachOneWarmup(SessionExercise e) {
    if (modeOf(e.id).isNotEmpty || isRepsOnly(e.id)) return;
    final slot = coachPlan.slots.where((x) => x.id == e.routineSlot).firstOrNull;
    if (slot == null || !slot.warmup) return;
    e.sets.removeWhere((st) => !st.counts);
    final first = e.sets.isEmpty ? 0.0 : e.sets.first.weight;
    e.sets.insert(0, SessionSet(10, first > 0 ? _coachWarmWeight(first) : 0, false, kind: SetKind.warmup));
  }

  /// No history yet: clear the made-up 20 kg default so the coach can ask
  /// for a start weight.
  void _coachCalibrate(SessionExercise e) {
    if (modeOf(e.id).isNotEmpty || isRepsOnly(e.id) || lastSetsFor(e.id).isNotEmpty) return;
    final low = progressRule(e.id).low;
    for (final st in e.sets) {
      st.weight = 0;
      if (st.counts) st.reps = low;
    }
  }

  void _coachComeback(WorkoutSession s) {
    for (final e in s.exercises) {
      if (modeOf(e.id).isNotEmpty || isRepsOnly(e.id)) continue;
      final working = e.sets.where((st) => st.counts && st.weight > 0).toList();
      if (working.isEmpty) continue;
      for (final st in working) {
        st.weight = deloadWeight(e.id, st.weight);
      }
      final warm = _coachWarmWeight(working.first.weight);
      for (final st in e.sets) {
        if (!st.counts) st.weight = warm;
      }
    }
    // Light session: does not move progression, and the existing
    // "light session" toggle can undo it.
    s.deload = true;
    s.lightened = true;
  }

  double _coachWarmWeight(double working) =>
      fromDisplayWeight(_roundTo(toDisplayWeight(working * 0.5), plateStep));

  /// The current session started more than a week after the last workout.
  bool get coachComebackSession {
    final s = session;
    return coachActive && s != null && s.deload && !deloadWeek && isCoachRoutine(s.routineId) && isComeback(lastWorkoutAt, DateTime.now());
  }

  /// This exercise has never been logged and still waits for a start weight.
  bool coachNeedsStartWeight(SessionExercise e) {
    if (!coachActive || modeOf(e.id).isNotEmpty || isRepsOnly(e.id)) return false;
    if (lastSetsFor(e.id).isNotEmpty) return false;
    return e.sets.where((st) => st.counts).every((st) => st.weight <= 0);
  }

  /// Fills every open set with the start weight (warm-up at 50 %).
  void coachSetStartWeight(int exIdx, double kg) {
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length || kg <= 0) return;
    final warm = _coachWarmWeight(kg);
    for (final st in s.exercises[exIdx].sets) {
      if (st.done) continue;
      st.weight = st.counts ? kg : warm;
    }
    persistNow();
    notifyListeners();
  }

  // --- Session helpers for the UI ----------------------------------------------

  /// First alternative for the "machine taken" button, or the main exercise
  /// again when already swapped.
  Exercise? coachBusyAlternative(int exIdx) {
    if (!coachActive || !isCoachRoutine(session?.routineId)) return null;
    final alts = sessionAltsFor(exIdx);
    return alts.isEmpty ? null : alts.first;
  }

  void coachSetEffort(int exIdx, int setIdx, Effort? effort) =>
      setSessionRpe(exIdx, setIdx, effort == null ? null : kEffortRpe[effort]);

  /// "Letztes Mal: 3 × 10 mit 40 kg" and "Heute Ziel: 3 × 11 mit 40 kg".
  ({String? last, String? goal}) coachLastAndGoal(String id, [int nth = 0]) {
    final mode = modeOf(id);
    final last = lastSetsFor(id, nth).where((l) => l.counts).toList();
    String? lastText;
    String? goalText;
    if (mode == 'time') {
      if (last.isNotEmpty) lastText = '${last.length} × ${durationLabel(last.map((l) => l.sec ?? 0).reduce(math.max))}';
      final hold = nextHoldSeconds(id, nth);
      if (hold != null) goalText = '${last.length} × ${durationLabel(hold)}';
    } else if (mode.isEmpty) {
      if (last.isNotEmpty) {
        final top = last.map((l) => l.weight).reduce(math.max);
        lastText = isRepsOnly(id)
            ? repsPattern([for (final l in last) l.reps])
            : '${repsPattern([for (final l in last) l.reps])} mit ${weightLabel(top)}';
      }
      final target = nextTarget(id);
      if (target != null) {
        goalText = isRepsOnly(id)
            ? repsPattern(target.perSet)
            : '${repsPattern(target.perSet)} mit ${weightLabel(target.weightKg)}';
      }
    }
    return (last: lastText, goal: goalText);
  }

  /// What changes next time, for the summary after a workout.
  List<({String name, String text, bool up})> coachNextTime(LoggedSession s) {
    final out = <({String name, String text, bool up})>[];
    final seen = <String>{};
    for (final e in s.exercises) {
      if (!seen.add(e.id) || !hasProgress(e.id) || modeOf(e.id).isNotEmpty) continue;
      final target = nextTarget(e.id);
      if (target == null) continue;
      final name = t.catalogName(e.id, e.name);
      final pattern = repsPattern(target.perSet);
      final w = weightLabel(target.weightKg);
      switch (target.move) {
        case NextMove.up:
          out.add((name: name, text: '$w · $pattern', up: true));
        case NextMove.deload:
          out.add((name: name, text: '$w · $pattern (leichter)', up: false));
        case NextMove.reps:
        case NextMove.addSet:
          out.add((name: name, text: 'mehr Wdh.: $pattern mit $w', up: false));
        case NextMove.hold:
        case NextMove.tough:
          break;
      }
    }
    out.sort((a, b) => (b.up ? 1 : 0) - (a.up ? 1 : 0));
    return out;
  }

  // --- Today screen data -------------------------------------------------------

  bool get weighedToday {
    final last = latestBodyweight;
    if (last == null) return false;
    final now = DateTime.now();
    return last.date.year == now.year && last.date.month == now.month && last.date.day == now.day;
  }

  ({double kcal, double protein, int kcalGoal, int proteinGoal}) get coachFoodToday {
    final eaten = totalOn(DateTime.now());
    final goals = activeGoals;
    return (kcal: eaten.kcal, protein: eaten.protein, kcalGoal: goals.kcal, proteinGoal: goals.protein);
  }
}
