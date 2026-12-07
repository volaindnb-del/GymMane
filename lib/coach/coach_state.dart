// COACH: coach behaviour that needs GymMane's state.
//
// This file is a `part` of fit_state.dart so it can see GymMane's private
// helpers. CoachState is mixed in last, which lets it wrap upstream methods
// with `super` calls instead of editing them. The decisions themselves live in
// coach_rules.dart and coach_body.dart as pure, tested functions.

part of '../state/fit_state.dart';

enum _CoachMove { none, doubleUp, underTwice }

/// GymMane areas coach mode hides that have no switch of their own.
/// [setTechniques]: linking supersets, cluster and rest-pause sets (a superset
/// the plan already has stays, and so does unlinking it).
enum CoachHide { tools, circuit, appImports, strava, widgets, moments, setTechniques }

mixin CoachState
    on FitCore,
        ToolsState,
        LibraryState,
        SettingsState,
        MeasuresState,
        PlacesState,
        MomentsState,
        TimelineState,
        StatsState,
        StepsState,
        RecoveryState,
        HealthState,
        RoutinesState,
        NutritionState,
        WorkoutState {
  /// Coach mode: guided plan, Today screen, coach hints and focus mode (hides
  /// what the plan does not need). On by default.
  bool coachMode = true;

  /// Version of the plan last written into GymMane's routines; 0 = never.
  int coachPlanVersion = 0;

  /// Which plan of [kCoachPlans] is running.
  String coachPlanId = kCoachPlanAB.id;

  /// When the running plan was picked (null = the start plan).
  DateTime? coachPlanSince;

  /// Goals, foods and recipes written once per [kCoachFoodVersion].
  int coachFoodVersion = 0;

  /// One-time defaults (reminders); 0 = not yet.
  int coachSetupVersion = 0;

  bool remindWeigh = true;
  bool remindWaist = true;
  bool remindTrain = true;

  /// Recipes starred for one-tap logging on the Today screen.
  final List<String> coachFavRecipes = [];

  /// Last time the calorie suggestion was accepted or dismissed.
  DateTime? kcalAnsweredOn;

  /// Last time the "next plan" hint was dismissed.
  DateTime? planHintDismissedOn;

  /// The user's own values of the switches focus mode turned off, restored
  /// when coach mode is switched off. Null = focus not applied.
  Map<String, bool>? focusKept;

  CoachPlan get coachPlan => coachPlanById(coachPlanId);

  /// The plan is installed and coach mode is on.
  bool get coachActive => coachMode && coachPlanVersion > 0;

  // --- Persistence ----------------------------------------------------------

  void _loadCoach(Object? raw) {
    final j = raw is Map ? raw : const {};
    coachMode = j['on'] as bool? ?? true;
    coachPlanVersion = (j['plan'] as num?)?.toInt() ?? 0;
    coachPlanId = j['pid'] as String? ?? kCoachPlanAB.id;
    coachPlanSince = DateTime.tryParse(j['since'] as String? ?? '');
    coachFoodVersion = (j['food'] as num?)?.toInt() ?? 0;
    coachSetupVersion = (j['setup'] as num?)?.toInt() ?? 0;
    remindWeigh = j['rw'] as bool? ?? true;
    remindWaist = j['rb'] as bool? ?? true;
    remindTrain = j['rt'] as bool? ?? true;
    coachFavRecipes
      ..clear()
      ..addAll(((j['fav'] as List?) ?? const []).whereType<String>());
    kcalAnsweredOn = DateTime.tryParse(j['kcalOn'] as String? ?? '');
    planHintDismissedOn = DateTime.tryParse(j['planHint'] as String? ?? '');
    final kept = j['kept'];
    focusKept = kept is Map ? {for (final e in kept.entries) '${e.key}': e.value == true} : null;
  }

  Map<String, dynamic> get _coachJson => {
        'on': coachMode,
        'plan': coachPlanVersion,
        'pid': coachPlanId,
        if (coachPlanSince != null) 'since': coachPlanSince!.toIso8601String(),
        'food': coachFoodVersion,
        'setup': coachSetupVersion,
        if (!remindWeigh) 'rw': false,
        if (!remindWaist) 'rb': false,
        if (!remindTrain) 'rt': false,
        if (coachFavRecipes.isNotEmpty) 'fav': coachFavRecipes,
        if (kcalAnsweredOn != null) 'kcalOn': kcalAnsweredOn!.toIso8601String(),
        if (planHintDismissedOn != null) 'planHint': planHintDismissedOn!.toIso8601String(),
        if (focusKept != null) 'kept': focusKept,
      };

  void _resetCoach() {
    coachMode = true;
    coachPlanVersion = 0;
    coachPlanId = kCoachPlanAB.id;
    coachPlanSince = null;
    coachFoodVersion = 0;
    coachSetupVersion = 0;
    remindWeigh = true;
    remindWaist = true;
    remindTrain = true;
    coachFavRecipes.clear();
    kcalAnsweredOn = null;
    planHintDismissedOn = null;
    focusKept = null;
  }

  /// Everything the coach does at app start: plan, focus, one-time defaults,
  /// reminders, and (async, needs the food library) goals and recipes.
  void coachStartup() {
    if (coachMode) _applyFocus();
    ensureCoachPlan();
    _coachSetup();
    syncCoachReminders();
    unawaited(ensureCoachFood());
  }

  void setCoachMode(bool on) {
    if (coachMode == on) return;
    coachMode = on;
    if (on) {
      _applyFocus();
      ensureCoachPlan();
      unawaited(ensureCoachFood());
    } else {
      _releaseFocus();
    }
    syncCoachReminders();
    _persist();
    notifyListeners();
  }

  /// Saves and repaints after a coach setting changed.
  void _coachChanged() {
    _persist();
    notifyListeners();
  }

  /// Public form of [_coachChanged] for coach code outside this library
  /// (the debug demo data).
  void coachDataChanged() {
    _dropCaches();
    _coachChanged();
  }

  /// One-time defaults: progress photos every 14 days (briefing 4.6); from v2
  /// GymMane's weekly day goal follows the plan instead of its default of 4;
  /// from v3 GymMane's placeholder identity ("InlitX" with a blue seal) goes,
  /// unless the user already set their own name.
  void _coachSetup() {
    if (!coachMode || coachSetupVersion >= 3) return;
    if (coachSetupVersion < 1) {
      photoIntervalDays = 14;
      syncPhotoReminder();
    }
    if (coachSetupVersion < 2) profile.weeklyGoal = coachPlan.perWeek;
    if (profile.name == kDefaultName && profile.handle.isEmpty) {
      profile.name = '';
      profile.badge = '';
    }
    coachSetupVersion = 3;
    _persist();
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

  /// Switches to another plan (phase 3). The old plan's routines are archived,
  /// not deleted, so history and records stay; progression continues per
  /// exercise where the new plan reuses one.
  void switchCoachPlan(String id) {
    final next = coachPlanById(id);
    if (next.id == coachPlanId) return;
    for (final w in coachPlan.workouts) {
      if (!next.workouts.any((x) => x.id == w.id)) routineById(w.id)?.archived = true;
    }
    coachPlanId = next.id;
    coachPlanSince = DateTime.now();
    profile.weeklyGoal = next.perWeek;
    planHintDismissedOn = null;
    _installCoachPlan(next);
    coachPlanVersion = next.version;
    _planChanged();
    syncCoachReminders();
  }

  /// Week on the running plan, 1-based (week 1 = calibration).
  int get coachPlanWeek => coachWeekNow;

  /// Briefing phase 3: after 8-12 weeks on a plan, offer the next one.
  bool get coachPlanHintDue {
    if (!coachActive || coachWeekNow < kPlanSwitchWeeks || coachFirstDay == null) return false;
    final dismissed = planHintDismissedOn;
    return dismissed == null || DateTime.now().difference(dismissed).inDays >= 14;
  }

  void dismissPlanHint() {
    planHintDismissedOn = DateTime.now();
    _coachChanged();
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
        color: routineById(w.id)?.color ?? -1,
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

  // --- Nutrition (briefing 4.5) ------------------------------------------------

  /// Goals, the foods the library lacks and the recipe pack. Needs the food
  /// library, so it waits for it to load.
  Future<void> ensureCoachFood() async {
    if (!coachMode) return;
    final wasReady = FoodLibrary.ready;
    await FoodLibrary.load();
    if (!coachMode) return;
    if (coachFoodVersion >= kCoachFoodVersion) {
      // Recipe macros on the Today screen need the library.
      if (!wasReady) notifyListeners();
      return;
    }
    _installCoachFood(firstTime: coachFoodVersion == 0);
    coachFoodVersion = kCoachFoodVersion;
    _coachChanged();
  }

  void _installCoachFood({required bool firstTime}) {
    for (final f in kCoachFoods) {
      // Keep the user's edits of a coach food.
      if (!foods.any((x) => x.id == f.id)) foods.add(f);
    }
    for (final r in kCoachRecipes) {
      final items = coachRecipeItems(r);
      if (items.length != r.items.length) continue;
      final recipe = Recipe(id: r.recipeId, name: r.name, items: items);
      final i = recipes.indexWhere((x) => x.id == r.recipeId);
      if (i >= 0) {
        recipes[i] = recipe.copyWith(photo: recipes[i].photo);
      } else {
        recipes.add(recipe);
      }
    }
    if (firstTime) {
      nutritionGoals = activeGoals.copyWith(
        kcal: kCoachKcal,
        protein: kCoachProtein,
        fat: kCoachFat,
        carbs: coachCarbsFor(kCoachKcal),
      );
      nutritionGoalsSet = true;
      stepsGoal = kCoachSteps;
    }
    _dropCaches();
  }

  /// The recipe as GymMane food entries, one per ingredient.
  List<FoodEntry> coachRecipeItems(CoachRecipe r) => [
        for (final ing in r.items)
          if (foodById(ing.foodId) case final f?) entryFor(f, servings: ing.grams / (f.grams > 0 ? f.grams : 100)),
      ];

  Macros coachRecipeMacros(CoachRecipe r) =>
      coachRecipeItems(r).fold(Macros.zero, (sum, e) => sum + e.total);

  bool isCoachFavorite(CoachRecipe r) => coachFavRecipes.contains(r.id);

  void toggleCoachFavorite(CoachRecipe r) {
    if (!coachFavRecipes.remove(r.id)) coachFavRecipes.add(r.id);
    _coachChanged();
  }

  List<CoachRecipe> get coachFavorites => [
        for (final id in coachFavRecipes)
          ?coachRecipeById(id),
      ];

  /// Logs one portion for today into the meal that fits the recipe and the
  /// time of day. Returns the entries so the caller can offer undo.
  List<FoodEntry> logCoachRecipe(CoachRecipe r, {Meal? meal}) {
    final items = coachRecipeItems(r);
    // Without the food library some ingredients would be missing.
    if (items.length != r.items.length) return const [];
    nutritionDay = _dayKey(DateTime.now());
    return logEntries(items, meal ?? mealForRecipe(r.cat, DateTime.now().hour));
  }

  void undoCoachLog(List<FoodEntry> added) {
    final ids = {for (final e in added) e.id};
    foodLog.removeWhere((e) => ids.contains(e.id));
    _dropCaches();
    _coachChanged();
  }

  /// Briefing 4.5: suggest a new calorie goal from the weight trend. Shown at
  /// most every 14 days, the evaluation window.
  KcalSuggestion? get coachKcalSuggestion {
    if (!coachActive || !nutritionBeta || !nutritionGoalsSet) return null;
    final answered = kcalAnsweredOn;
    if (answered != null && DateTime.now().difference(answered).inDays < 14) return null;
    return kcalSuggestion(coachDailyWeights, DateTime.now(), nutritionGoals.kcal);
  }

  void answerKcalSuggestion({required bool accept}) {
    final s = coachKcalSuggestion;
    if (accept && s != null) {
      final g = nutritionGoals;
      nutritionGoals = g.copyWith(kcal: s.to, carbs: coachCarbsFor(s.to, protein: g.protein, fat: g.fat));
      nutritionGoalsSet = true;
    }
    kcalAnsweredOn = DateTime.now();
    _coachChanged();
  }

  // --- Body (briefing 4.6) -------------------------------------------------------

  List<DayWeight> get coachDailyWeights => _remember('coachDaily', () => dailyWeights(bodyweight), bodyweight.length);

  double? get coachAverage7 => average7(coachDailyWeights, DateTime.now());

  double? get coachWeeklyRate => weeklyRate(coachDailyWeights, DateTime.now());

  bool get waistMeasuredToday {
    final now = DateTime.now();
    return measures.any((m) => m.key == 'waist' && _dayKey(m.date) == _dayKey(now));
  }

  // --- Reminders ---------------------------------------------------------------------

  void syncCoachReminders() {
    if (!coachActive) {
      CoachReminders.instance.cancelAll();
      return;
    }
    final now = DateTime.now();
    CoachReminders.instance.sync(
      weighIns: remindWeigh ? CoachReminderPlan.weighIns(now, weighedToday: weighedToday) : const [],
      waist: remindWaist ? CoachReminderPlan.waist(now, measuredToday: waistMeasuredToday) : const [],
      training: remindTrain ? CoachReminderPlan.training(now, lastWorkoutAt) : const [],
      trainBody: CoachText.trainReminderBody(coachNextRoutine?.name ?? 'Training A'),
    );
  }

  bool get remindPhotos => photoIntervalDays > 0;

  void setCoachReminder(String which, bool on) {
    switch (which) {
      case 'weigh':
        remindWeigh = on;
      case 'waist':
        remindWaist = on;
      case 'train':
        remindTrain = on;
      case 'photos':
        setPhotoInterval(on ? 14 : 0);
    }
    syncCoachReminders();
    _coachChanged();
  }

  @override
  void finishSession() {
    super.finishSession();
    syncCoachReminders();
  }

  @override
  void addBodyweight(double kg, {String note = ''}) {
    super.addBodyweight(kg, note: note);
    syncCoachReminders();
  }

  @override
  void addMeasure(String key, double shown, {DateTime? date, String note = '', double? left, double? right}) {
    super.addMeasure(key, shown, date: date, note: note, left: left, right: right);
    if (key == 'waist') syncCoachReminders();
  }

  // --- Focus mode (briefing 4.7) -----------------------------------------------------

  /// Areas without a switch of their own that coach mode hides.
  bool coachHides(CoachHide area) => coachMode;

  /// Turns off GymMane's own switches for what the plan does not need and
  /// remembers the user's values. The user can still turn any of them back on
  /// in the settings; that choice sticks.
  void _applyFocus() {
    final kept = focusKept;
    if (kept != null) {
      // Added to the list later: switch it off once on installs that already
      // run focus mode. The per-muscle "Heutiges Volumen" vote rewrites the set
      // counts of the plan's routines, which the coach plan fixes.
      if (!kept.containsKey('tune')) {
        kept['tune'] = muscleTune;
        muscleTune = false;
        _persist();
      }
      return;
    }
    focusKept = {
      'gamify': gamification,
      'pass': passOn,
      'routes': routesOn,
      'recovery': recoveryOn,
      'ai': aiOn,
      'voice': voiceCoach,
      'nfc': nfcTag,
      'hr': hcHeart,
      'recs': showRecommended,
      'checkin': askCheckIn,
      'supp': trackers.contains(Tracker.supplements),
      'fast': trackers.contains(Tracker.fasting),
      'tune': muscleTune,
    };
    gamification = false;
    muscleTune = false;
    passOn = false;
    routesOn = false;
    recoveryOn = false;
    aiOn = false;
    voiceCoach = false;
    nfcTag = false;
    hcHeart = false;
    showRecommended = false;
    askCheckIn = false;
    trackers
      ..remove(Tracker.supplements)
      ..remove(Tracker.fasting);
    syncSupplementReminder();
    _persist();
  }

  void _releaseFocus() {
    final kept = focusKept;
    if (kept == null) return;
    bool was(String k, bool fallback) => kept[k] ?? fallback;
    gamification = was('gamify', true);
    passOn = was('pass', true);
    routesOn = was('routes', true);
    recoveryOn = was('recovery', true);
    aiOn = was('ai', true);
    voiceCoach = was('voice', false);
    nfcTag = was('nfc', false);
    hcHeart = was('hr', false);
    showRecommended = was('recs', true);
    askCheckIn = was('checkin', true);
    muscleTune = was('tune', true);
    if (was('supp', true)) trackers.add(Tracker.supplements);
    if (was('fast', false)) trackers.add(Tracker.fasting);
    focusKept = null;
    syncSupplementReminder();
    _persist();
  }

  // --- Weekly report (phase 3) ----------------------------------------------------------

  /// "Diese Woche: 3 Trainings, -0,6 kg, Brustpresse +5 kg".
  ({DateTime start, int workouts, int goal, double? weight, List<LiftGain> gains}) coachWeekReport(DateTime weekStart) {
    final start = _dayKey(weekStart);
    final end = shiftDays(start, 6);
    final inWeek = [
      for (final s in sessions)
        if (!_dayKey(s.day).isBefore(start) && !_dayKey(s.day).isAfter(end)) s,
    ];
    final gains = [
      for (final g in liftGains(sessions, start, end))
        (id: g.id, name: t.catalogName(g.id, exerciseById(g.id)?.name ?? g.name), from: g.from, to: g.to),
    ];
    return (
      start: start,
      workouts: inWeek.length,
      goal: coachPlan.perWeek,
      weight: weekWeightChange(coachDailyWeights, start),
      gains: gains,
    );
  }

  /// This week's report; on Monday and Tuesday last week's, which is complete,
  /// unless there was no training before this week (a fresh start).
  ({DateTime start, int workouts, int goal, double? weight, List<LiftGain> gains}) get coachReportNow {
    final now = DateTime.now();
    final thisWeek = weekStartOf(now);
    final early = _dayKey(now).difference(thisWeek).inDays < 2 &&
        sessions.any((s) => _dayKey(s.day).isBefore(thisWeek));
    return coachWeekReport(early ? shiftDays(thisWeek, -7) : thisWeek);
  }
}
