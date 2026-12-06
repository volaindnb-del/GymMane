// Pure coach decisions: no Flutter, no app state, easy to unit test.
//
// Everything here takes plain inputs (logged sets, dates, numbers) and returns
// a decision. CoachState (coach_state.dart) wires these into GymMane.

import '../models/workout.dart';

/// Quick effort feedback after a set. Stored in GymMane's existing per-set
/// RPE field so history, CSV export and backups keep working unchanged.
enum Effort { easy, ok, hard }

/// RPE written for each effort tap. RIR = 10 - RPE.
const Map<Effort, double> kEffortRpe = {
  Effort.easy: 6, // about 4 reps left
  Effort.ok: 8, // about 2 reps left
  Effort.hard: 10, // nothing left
};

/// Highest RPE that still counts as "easy" when reading old sets.
const double kEasyRpeMax = 6.5;

Effort? effortOf(double? rpe) {
  if (rpe == null) return null;
  if (rpe <= kEasyRpeMax) return Effort.easy;
  if (rpe < 9.5) return Effort.ok;
  return Effort.hard;
}

/// True when a strict majority of the working sets fell short of [low].
///
/// 9/8/7 in an 8-12 range is normal fatigue (one short set), 8/7/6 is not.
bool underRange(List<LoggedSet> working, int low) {
  final sets = working.where((s) => s.counts).toList();
  if (sets.isEmpty || low <= 0) return false;
  final short = sets.where((s) => s.reps < low).length;
  return short * 2 > sets.length;
}

/// Briefing rule 4: two sessions in a row under the lower bound at the same
/// weight. [history] is newest first, one entry per session, each with that
/// session's working weight and sets.
bool underRangeTwice(List<({double weight, List<LoggedSet> sets})> history, int low) {
  if (history.length < 2) return false;
  final a = history[0], b = history[1];
  if ((a.weight - b.weight).abs() > 0.01) return false;
  return underRange(a.sets, low) && underRange(b.sets, low);
}

/// Briefing rule 6: every working set was tapped "easy".
bool allEasy(List<LoggedSet> working) {
  final sets = working.where((s) => s.counts).toList();
  return sets.isNotEmpty && sets.every((s) => effortOf(s.rpe) == Effort.easy);
}

/// Every working set reached the top of the range.
bool allAtTop(List<LoggedSet> working, int high) {
  final sets = working.where((s) => s.counts).toList();
  return sets.isNotEmpty && sets.every((s) => s.reps >= high);
}

/// Weight lowered by [pct] percent and snapped down to [grid], always at least
/// one grid step below [weight] (never below zero).
double lowerBy(double weight, int pct, double grid) {
  if (weight <= 0) return 0;
  final g = grid <= 0 ? 0.5 : grid;
  var next = ((weight * (100 - pct) / 100) / g).round() * g;
  if (next >= weight - 0.001) next = weight - g;
  next = next < 0 ? 0 : next;
  return (next * 1000).round() / 1000;
}

/// Coach week number, 1-based, counted from the first coach session.
/// Week 1 is the calibration week.
int coachWeek(DateTime? firstCoachDay, DateTime now) {
  if (firstCoachDay == null) return 1;
  final a = DateTime(firstCoachDay.year, firstCoachDay.month, firstCoachDay.day);
  final b = DateTime(now.year, now.month, now.day);
  final days = b.difference(a).inDays;
  return days < 0 ? 1 : days ~/ 7 + 1;
}

bool isCalibrationWeek(DateTime? firstCoachDay, DateTime now) => coachWeek(firstCoachDay, now) <= 1;

/// What the Today screen should say. Ordered by priority in [todaySituation].
enum Situation {
  /// No training logged yet.
  firstTime,

  /// Already trained today.
  doneToday,

  /// Less than 24 h since the last workout: suggest cardio or a walk.
  tooSoon,

  /// More than 7 days without training: welcome back, weights -10 %.
  comeback,

  /// GymMane's deload week is running.
  deloadWeek,

  /// Week 1: find your weights.
  calibration,

  /// Nothing special: next workout is due.
  ready,
}

const Duration kTooSoon = Duration(hours: 24);
const int kComebackDays = 7;

/// More than [kComebackDays] full days since [last].
bool isComeback(DateTime? last, DateTime now) {
  if (last == null) return false;
  final a = DateTime(last.year, last.month, last.day);
  final b = DateTime(now.year, now.month, now.day);
  return b.difference(a).inDays > kComebackDays;
}

Situation todaySituation({
  required DateTime? lastWorkout,
  required DateTime now,
  required bool trainedToday,
  required bool deloadWeek,
  required DateTime? firstCoachDay,
}) {
  if (lastWorkout == null) return Situation.firstTime;
  if (trainedToday) return Situation.doneToday;
  if (now.difference(lastWorkout) < kTooSoon) return Situation.tooSoon;
  if (isComeback(lastWorkout, now)) return Situation.comeback;
  if (deloadWeek) return Situation.deloadWeek;
  if (isCalibrationWeek(firstCoachDay, now)) return Situation.calibration;
  return Situation.ready;
}

/// "3 × 10" when all sets match, else "10/9/8".
String repsPattern(List<int> reps) {
  if (reps.isEmpty) return '';
  final same = reps.every((r) => r == reps.first);
  return same ? '${reps.length} × ${reps.first}' : reps.join('/');
}
