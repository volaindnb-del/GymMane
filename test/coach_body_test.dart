import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/coach/coach_body.dart';
import 'package:gymmane/coach/coach_reminders.dart';
import 'package:gymmane/models/workout.dart';

final DateTime _now = DateTime(2026, 3, 18, 12); // a Wednesday

DateTime _day(int daysAgo, [int hour = 7]) => DateTime(_now.year, _now.month, _now.day - daysAgo, hour);

/// One weigh-in a day for [days] days, losing [perWeek] kg a week, ending today.
List<DayWeight> _trend(double perWeek, {int days = 28, double start = 98}) => dailyWeights([
      for (var i = days; i >= 0; i--) BodyweightEntry(_day(i), start + perWeek * (days - i) / 7),
    ]);

LoggedSession _session(int daysAgo, Map<String, double> top) => LoggedSession(_day(daysAgo, 18), 3600, [
      for (final e in top.entries)
        LoggedExercise(e.key, e.key, 'chest', [
          LoggedSet(10, e.value / 2, kind: SetKind.warmup),
          LoggedSet(10, e.value),
          LoggedSet(9, e.value),
        ]),
    ]);

void main() {
  group('weight average', () {
    test('several weigh-ins on one day count as their mean', () {
      final d = dailyWeights([
        BodyweightEntry(_day(1, 7), 98),
        BodyweightEntry(_day(1, 20), 99),
        BodyweightEntry(_day(0, 7), 97),
      ]);
      expect(d.length, 2);
      expect(d.first.kg, 98.5);
      expect(d.last.day, DateTime(2026, 3, 18));
    });

    test('7-day average uses only the last 7 days', () {
      final d = dailyWeights([
        BodyweightEntry(_day(7), 120), // 8 days incl. today: outside
        for (var i = 0; i < 7; i++) BodyweightEntry(_day(i), 100),
      ]);
      expect(average7(d, _now), 100);
      expect(average7(d, _now, minCount: 8), isNull);
    });

    test('the chart line has one point per day from the first weigh-in', () {
      final d = dailyWeights([BodyweightEntry(_day(3), 100), BodyweightEntry(_day(0), 98)]);
      final line = averageLine(d, _now);
      expect(line.length, 4);
      expect(line.first.kg, 100);
      expect(line.last.kg, 99);
    });
  });

  group('weekly rate', () {
    test('steady loss gives the weekly rate', () {
      expect(weeklyRate(_trend(-0.7), _now), closeTo(-0.7, 0.01));
    });

    test('needs 3 weigh-ins in both windows', () {
      final d = dailyWeights([
        BodyweightEntry(_day(14), 100),
        BodyweightEntry(_day(15), 100),
        for (var i = 0; i < 5; i++) BodyweightEntry(_day(i), 99),
      ]);
      expect(weeklyRate(d, _now), isNull);
    });

    test('target corridor is 0.5 to 0.9 kg a week', () {
      expect(onTrack(-0.5), isTrue);
      expect(onTrack(-0.9), isTrue);
      expect(onTrack(-0.3), isFalse);
      expect(onTrack(-1.1), isFalse);
      expect(onTrack(0.2), isFalse);
    });
  });

  group('calorie suggestion', () {
    test('in the corridor: no suggestion', () {
      expect(kcalSuggestion(_trend(-0.7), _now, 2450), isNull);
      expect(kcalSuggestion(_trend(-0.35), _now, 2450), isNull);
      expect(kcalSuggestion(_trend(-0.95), _now, 2450), isNull);
    });

    test('losing less than 0.3 kg a week: 100 kcal less', () {
      final s = kcalSuggestion(_trend(-0.2), _now, 2450)!;
      expect(s.move, KcalMove.lower);
      expect(s.to, 2350);
    });

    test('hardly losing: 150 kcal less, rounded to 50', () {
      final s = kcalSuggestion(_trend(0), _now, 2450)!;
      expect(s.move, KcalMove.lower);
      expect(s.to, 2300);
      expect(kcalSuggestion(_trend(0.1), _now, 2420)!.to, 2250);
    });

    test('never below 1,800 kcal', () {
      expect(kcalSuggestion(_trend(0), _now, 1900)!.to, 1800);
      expect(kcalSuggestion(_trend(0), _now, 1800), isNull);
    });

    test('losing more than 1 kg a week: eat more', () {
      final s = kcalSuggestion(_trend(-1.1), _now, 2300)!;
      expect(s.move, KcalMove.raise);
      expect(s.to, 2400);
      expect(kcalSuggestion(_trend(-1.5), _now, 2300)!.to, 2450);
    });

    test('without enough weigh-ins: nothing', () {
      expect(kcalSuggestion(_trend(0, days: 5), _now, 2450), isNull);
    });
  });

  group('weekly report', () {
    final weekStart = DateTime(2026, 3, 16); // Monday

    test('lift gains compare the week against the last top weight before it', () {
      final sessions = [
        _session(14, {'press': 50, 'row': 40}),
        _session(9, {'press': 55, 'row': 40, 'curl': 12}),
        _session(1, {'press': 60, 'row': 40}),
        _session(0, {'press': 57.5}),
      ];
      final g = liftGains(sessions, weekStart, weekStart.add(const Duration(days: 6)));
      expect(g.length, 1);
      expect(g.single.id, 'press');
      expect(g.single.from, 55);
      expect(g.single.to, 60);
    });

    test('a new exercise is not a gain; biggest gain first', () {
      final sessions = [
        _session(9, {'a': 50, 'b': 20}),
        _session(1, {'a': 52.5, 'b': 30, 'new': 40}),
      ];
      final g = liftGains(sessions, weekStart, weekStart.add(const Duration(days: 6)));
      expect([for (final x in g) x.id], ['b', 'a']);
    });

    test('weight change is this week mean minus last week mean', () {
      final d = dailyWeights([
        BodyweightEntry(DateTime(2026, 3, 10), 98.2),
        BodyweightEntry(DateTime(2026, 3, 12), 97.8),
        BodyweightEntry(DateTime(2026, 3, 16), 97.6),
        BodyweightEntry(DateTime(2026, 3, 18), 97.2),
      ]);
      expect(weekWeightChange(d, weekStart), closeTo(-0.6, 0.001));
      expect(weekWeightChange(d, DateTime(2026, 3, 23)), isNull);
    });
  });

  group('reminder plan', () {
    test('weigh-in at 8:00 every day, today skipped once weighed', () {
      final early = DateTime(2026, 3, 18, 6);
      final a = CoachReminderPlan.weighIns(early, weighedToday: false, days: 3);
      expect(a, [DateTime(2026, 3, 18, 8), DateTime(2026, 3, 19, 8), DateTime(2026, 3, 20, 8)]);
      final b = CoachReminderPlan.weighIns(early, weighedToday: true, days: 3);
      expect(b.first, DateTime(2026, 3, 19, 8));
      final late = CoachReminderPlan.weighIns(DateTime(2026, 3, 18, 9), weighedToday: false, days: 3);
      expect(late.first, DateTime(2026, 3, 19, 8));
    });

    test('waist on Sundays at 9:00', () {
      final w = CoachReminderPlan.waist(_now, measuredToday: false, weeks: 2);
      expect(w, [DateTime(2026, 3, 22, 9), DateTime(2026, 3, 29, 9)]);
      final sunday = DateTime(2026, 3, 22, 7);
      expect(CoachReminderPlan.waist(sunday, measuredToday: true, weeks: 1), [DateTime(2026, 3, 29, 9)]);
    });

    test('training reminder from the 3rd day after the last workout', () {
      expect(CoachReminderPlan.training(_now, null), isEmpty);
      final t = CoachReminderPlan.training(_now, DateTime(2026, 3, 17, 18), max: 3);
      expect(t, [DateTime(2026, 3, 20, 17), DateTime(2026, 3, 21, 17), DateTime(2026, 3, 22, 17)]);
      // Long break: only future reminders.
      final late = CoachReminderPlan.training(_now, DateTime(2026, 3, 1, 18), max: 2);
      expect(late, [DateTime(2026, 3, 18, 17), DateTime(2026, 3, 19, 17)]);
    });
  });
}
