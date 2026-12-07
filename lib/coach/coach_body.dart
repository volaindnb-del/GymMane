// Pure body and nutrition decisions: 7-day weight average, weekly rate,
// calorie suggestion and the weekly report numbers. No Flutter, no app state.

import 'dart:math' as math;

import '../models/workout.dart';

typedef DayWeight = ({DateTime day, double kg});

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// One value per calendar day (the mean if weighed more than once), oldest
/// first.
List<DayWeight> dailyWeights(Iterable<BodyweightEntry> entries) {
  final sums = <DateTime, (double, int)>{};
  for (final e in entries) {
    final d = dayOf(e.date);
    final (s, n) = sums[d] ?? (0.0, 0);
    sums[d] = (s + e.kg, n + 1);
  }
  final days = sums.keys.toList()..sort();
  return [for (final d in days) (day: d, kg: sums[d]!.$1 / sums[d]!.$2)];
}

/// Mean of the weigh-ins in the 7 days ending on [day], or null with fewer
/// than [minCount] weigh-ins in that window.
double? average7(List<DayWeight> daily, DateTime day, {int minCount = 1}) {
  final end = dayOf(day);
  final start = end.subtract(const Duration(days: 6));
  var sum = 0.0;
  var n = 0;
  for (final w in daily) {
    if (w.day.isBefore(start) || w.day.isAfter(end)) continue;
    sum += w.kg;
    n++;
  }
  return n < math.max(1, minCount) ? null : sum / n;
}

/// The 7-day average for every calendar day from the first weigh-in to
/// [until], for the chart line.
List<DayWeight> averageLine(List<DayWeight> daily, DateTime until) {
  if (daily.isEmpty) return const [];
  final out = <DayWeight>[];
  final last = dayOf(until);
  for (var d = daily.first.day; !d.isAfter(last); d = DateTime(d.year, d.month, d.day + 1)) {
    final a = average7(daily, d);
    if (a != null) out.add((day: d, kg: a));
  }
  return out;
}

/// Weekly change of the 7-day average over the last 14 days, in kg per week
/// (negative = losing). Needs 3 weigh-ins in each window.
double? weeklyRate(List<DayWeight> daily, DateTime now) {
  final a = average7(daily, now, minCount: 3);
  final b = average7(daily, dayOf(now).subtract(const Duration(days: 14)), minCount: 3);
  if (a == null || b == null) return null;
  return (a - b) / 2;
}

/// Target corridor: lose 0.5 to 0.9 kg per week.
const double kLossMin = 0.5;
const double kLossMax = 0.9;

/// Calorie suggestion thresholds from the briefing.
const double kLossTooSlow = 0.3;
const double kLossTooFast = 1.0;
const int kKcalFloor = 1800;

enum KcalMove { lower, raise }

typedef KcalSuggestion = ({KcalMove move, int from, int to, double rate});

/// Briefing 4.5: the 7-day average fell by less than 0.3 kg/week over two
/// weeks: lower the goal by 100-150 kcal. Fell by more than 1 kg/week: raise
/// it. Only a suggestion; the user confirms.
KcalSuggestion? kcalSuggestion(List<DayWeight> daily, DateTime now, int kcal) {
  final rate = weeklyRate(daily, now);
  if (rate == null || kcal <= 0) return null;
  final loss = -rate;
  if (loss < kLossTooSlow) {
    final step = loss < kLossTooSlow / 2 ? 150 : 100;
    final to = math.max(kKcalFloor, _round50(kcal - step));
    if (to >= kcal) return null;
    return (move: KcalMove.lower, from: kcal, to: to, rate: rate);
  }
  if (loss > kLossTooFast) {
    final step = loss > kLossTooFast * 1.3 ? 150 : 100;
    return (move: KcalMove.raise, from: kcal, to: _round50(kcal + step), rate: rate);
  }
  return null;
}

int _round50(int v) => (v / 50).round() * 50;

/// Rate inside the target corridor.
bool onTrack(double rate) => -rate >= kLossMin - 0.001 && -rate <= kLossMax + 0.001;

// --- Weekly report --------------------------------------------------------------------

typedef LiftGain = ({String id, String name, double from, double to});

/// Exercises whose top working weight this week beat their last top weight
/// before [weekStart]. Biggest gain first.
List<LiftGain> liftGains(List<LoggedSession> sessions, DateTime weekStart, DateTime weekEnd) {
  final start = dayOf(weekStart);
  final end = dayOf(weekEnd);
  final sorted = [...sessions]..sort((a, b) => a.date.compareTo(b.date));
  final before = <String, double>{};
  final week = <String, (String, double)>{};
  for (final s in sorted) {
    final d = dayOf(s.date);
    final inWeek = !d.isBefore(start) && !d.isAfter(end);
    if (d.isAfter(end)) continue;
    for (final e in s.exercises) {
      final top = e.topWeight;
      if (top <= 0) continue;
      if (inWeek) {
        final prev = week[e.id]?.$2 ?? 0;
        if (top > prev) week[e.id] = (e.name, top);
      } else {
        before[e.id] = top;
      }
    }
  }
  final out = <LiftGain>[];
  for (final MapEntry(key: id, value: (name, top)) in week.entries) {
    final from = before[id];
    if (from == null || top <= from + 0.001) continue;
    out.add((id: id, name: name, from: from, to: top));
  }
  out.sort((a, b) => (b.to - b.from).compareTo(a.to - a.from));
  return out;
}

/// Change of the mean weigh-in of this week against the week before, or null
/// without weigh-ins in both.
double? weekWeightChange(List<DayWeight> daily, DateTime weekStart) {
  final start = dayOf(weekStart);
  final prevStart = start.subtract(const Duration(days: 7));
  final end = start.add(const Duration(days: 7));
  double? mean(DateTime a, DateTime b) {
    final xs = [for (final w in daily) if (!w.day.isBefore(a) && w.day.isBefore(b)) w.kg];
    return xs.isEmpty ? null : xs.reduce((x, y) => x + y) / xs.length;
  }

  final now = mean(start, end);
  final prev = mean(prevStart, start);
  if (now == null || prev == null) return null;
  return now - prev;
}
