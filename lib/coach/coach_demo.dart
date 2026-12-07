// COACH: demo data for testing on the PC (debug builds only). Fills weeks of
// workouts, weigh-ins and meals so the weekly report, the weight trend, the
// calorie suggestion, the comeback rule and the plan hint can be checked
// without waiting for real weeks. Never reachable in a release build.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/measure.dart';
import '../models/workout.dart';
import '../services/food_library.dart';
import '../state/fit_state.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/ui_kit.dart';
import 'coach_food.dart';
import 'coach_plan.dart';

/// Start weights per exercise for the demo (kg, dumbbells per hand).
const Map<String, double> _start = {
  '7zdxRTl': 80, 'WbNq5Xu': 40, 'wide-grip-lat-pulldown': 45, 'nUwVh7b': 14, '67n3r98': 30,
  'hack-squat-machine': 60, 'fUBheHs': 40, 'ns0SIbU': 16, 'C5jncD2': 30, 'goJ6ezq': 5,
  '3ZflifB': 20, 'NbVPDMW': 10,
};

enum DemoScenario {
  history('4 Wochen Verlauf', 'A/B 3× pro Woche, Gewicht sinkt zu langsam → kcal-Vorschlag'),
  fastLoss('Zu schnell abgenommen', '4 Wochen, −1,3 kg pro Woche → Vorschlag: mehr essen'),
  yesterday('Gestern spät trainiert', 'Letztes Training gestern um 23:30 → „Heute besser Cardio“'),
  comeback('10 Tage Pause', 'Willkommen zurück, Gewichte −10 %'),
  planDue('9 Wochen auf Plan A/B', 'Hinweis auf Plan C'),
  empty('Leerer Start', 'Alles löschen, Coach neu einrichten');

  const DemoScenario(this.title, this.detail);
  final String title;
  final String detail;
}

Future<void> showCoachDemo(BuildContext context) => showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheet) => AppSheet(children: [
        const SheetTitle('Testdaten', subtitle: 'Löscht alle Daten in diesem Browser und lädt ein Szenario.'),
        const SizedBox(height: 16),
        OptionGroup([
          for (final s in DemoScenario.values)
            OptionItem(s.title, detail: s.detail, onTap: () async {
              final nav = Navigator.of(sheet);
              nav.popUntil((r) => r.isFirst);
              await loadCoachDemo(s);
              fit.goHome();
              if (!nav.mounted) return;
              showNotchToast(nav.context, 'Testdaten: ${s.title}');
            }),
        ]),
      ]),
    );

Future<void> loadCoachDemo(DemoScenario s, {DateTime? now}) async {
  if (!kDebugMode) return;
  final today = now ?? DateTime.now();
  final lang = fit.language;
  fit.resetAllData();
  fit.onboarded = true;
  fit.setLanguage(lang);
  fit.coachStartup();
  await FoodLibrary.load();
  await fit.ensureCoachFood();

  switch (s) {
    case DemoScenario.empty:
      break;
    case DemoScenario.history:
      _workouts(today, weeks: 4, lastDaysAgo: 2);
      _weights(today, days: 28, perWeek: -0.15);
      _food(today);
    case DemoScenario.fastLoss:
      _workouts(today, weeks: 4, lastDaysAgo: 2);
      _weights(today, days: 28, perWeek: -1.3);
      _food(today);
    case DemoScenario.yesterday:
      _workouts(today, weeks: 2, lastDaysAgo: 1, lastHour: 23);
      _weights(today, days: 14, perWeek: -0.6);
    case DemoScenario.comeback:
      _workouts(today, weeks: 3, lastDaysAgo: 10);
      _weights(today, days: 30, perWeek: -0.5, skipLast: 10);
    case DemoScenario.planDue:
      _workouts(today, weeks: 9, lastDaysAgo: 2);
      _weights(today, days: 63, perWeek: -0.7);
  }
  fit.sessions.sort((a, b) => a.date.compareTo(b.date));
  final last = fit.sessions.isEmpty ? null : fit.sessions.last.routineId;
  final ids = fit.rotationIds;
  if (last != null && ids.contains(last)) fit.rotationNextId = ids[(ids.indexOf(last) + 1) % ids.length];
  fit.coachDataChanged();
  fit.persistNow();
}

/// 3 workouts a week (Mon/Wed/Fri pattern), A and B alternating, double
/// progression: +1 rep per session, at the top of the range +1 step.
void _workouts(DateTime now, {required int weeks, required int lastDaysAgo, int lastHour = 18}) {
  final plan = fit.coachPlan;
  final days = <DateTime>[];
  final lastDay = DateTime(now.year, now.month, now.day - lastDaysAgo, lastHour, lastHour == 23 ? 30 : 0);
  var d = lastDay;
  while (days.length < weeks * 3) {
    days.add(d);
    d = d.subtract(Duration(days: days.length.isOdd ? 3 : 2));
  }
  final ordered = days.reversed.toList();
  final count = <String, int>{};
  for (final (i, day) in ordered.indexed) {
    final workout = plan.workouts[i % plan.workouts.length];
    final exercises = <LoggedExercise>[];
    for (final slot in workout.slots) {
      final ex = fit.exerciseById(slot.exercise);
      if (ex == null) continue;
      if (slot.mode != SlotMode.weight) {
        exercises.add(LoggedExercise(ex.id, ex.name, ex.primary, [
          for (var k = 0; k < slot.sets; k++) LoggedSet(0, 0, sec: slot.seconds),
        ]));
        continue;
      }
      final n = count[ex.id] = (count[ex.id] ?? -1) + 1;
      final span = slot.high - slot.low + 1;
      final steps = n ~/ span;
      final reps = slot.low + n % span;
      final kg = (_start[ex.id] ?? 20) + steps * slot.step.kg;
      exercises.add(LoggedExercise(ex.id, ex.name, ex.primary, [
        if (slot.warmup) LoggedSet(10, (kg / 2).roundToDouble(), kind: SetKind.warmup),
        for (var k = 0; k < slot.sets; k++) LoggedSet(math.max(slot.low, reps - (k == slot.sets - 1 ? 1 : 0)), kg, rpe: 8),
      ]));
    }
    fit.sessions.add(LoggedSession(day, 55 * 60, exercises, routineId: workout.id, name: workout.name));
  }
}

/// Daily weigh-ins at 7:30 from 98 kg with +/-0.6 kg noise.
void _weights(DateTime now, {required int days, required double perWeek, int skipLast = 0}) {
  final rnd = math.Random(7);
  for (var i = days; i >= skipLast; i--) {
    if (rnd.nextDouble() < 0.12) continue;
    final day = DateTime(now.year, now.month, now.day - i, 7, 30);
    final kg = 98 + perWeek * (days - i) / 7 + (rnd.nextDouble() - 0.5) * 1.2;
    fit.bodyweight.add(BodyweightEntry(day, (kg * 10).round() / 10));
    if (day.weekday == DateTime.sunday) {
      fit.measures.add(BodyMeasure(day, 'waist', 104 - (days - i) * 0.05));
    }
  }
  if (fit.bodyweight.isNotEmpty) fit.profile.weightKg = fit.bodyweight.last.kg;
}

void _food(DateTime now) {
  fit.toggleCoachFavorite(kCoachRecipes.firstWhere((r) => r.id == 'porridge'));
  fit.toggleCoachFavorite(kCoachRecipes.firstWhere((r) => r.id == 'protein-shake'));
  fit.logCoachRecipe(kCoachRecipes.firstWhere((r) => r.id == 'porridge'));
}
