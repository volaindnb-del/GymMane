// Phase 2 and 3 state: focus mode, recipes and goals, calorie suggestion,
// plan switch, plan hint and the weekly report.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/coach/coach_body.dart';
import 'package:gymmane/coach/coach_food.dart';
import 'package:gymmane/coach/coach_plan.dart';
import 'package:gymmane/coach/coach_reminders.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/help_topics.dart';
import 'package:gymmane/screens/settings_screen.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

CoachRecipe _recipe(String id) => kCoachRecipes.firstWhere((r) => r.id == id);

DateTime _ago(int days, [int hour = 18]) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day - days, hour);
}

void _workout(String routine, int daysAgo, {double kg = 50}) => fit.sessions.add(LoggedSession(
      _ago(daysAgo),
      3600,
      [LoggedExercise('7zdxRTl', 'Leg press', 'quads', [LoggedSet(10, kg), LoggedSet(10, kg)])],
      routineId: routine,
    ));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    CoachReminders.instance.enabled = false;
    FoodLibrary.parse(File('assets/data/foods.tsv').readAsStringSync());
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
    fit.startCountdown = false;
  });

  group('focus mode', () {
    setUp(() {
      fit.gamification = true;
      fit.aiOn = true;
      fit.passOn = true;
      if (!fit.trackers.contains(Tracker.supplements)) fit.trackers.add(Tracker.supplements);
      fit.coachStartup();
    });

    test('coach mode hides the extras without deleting anything', () {
      expect(fit.coachActive, isTrue);
      expect(fit.gamification, isFalse);
      expect(fit.aiOn, isFalse);
      expect(fit.passOn, isFalse);
      expect(fit.askCheckIn, isFalse);
      expect(fit.trackers, isNot(contains(Tracker.supplements)));
      expect(fit.coachHides(CoachHide.tools), isTrue);
      expect(fit.coachHides(CoachHide.setTechniques), isTrue);
    });

    test('turning coach mode off restores the user\'s switches', () {
      fit.setCoachMode(false);
      expect(fit.gamification, isTrue);
      expect(fit.aiOn, isTrue);
      expect(fit.passOn, isTrue);
      expect(fit.trackers, contains(Tracker.supplements));
      expect(fit.coachHides(CoachHide.tools), isFalse);
      fit.setCoachMode(true);
      expect(fit.gamification, isFalse);
    });

    test('a switch turned on by hand in coach mode stays on after a restart', () {
      fit.gamification = true;
      fit.coachStartup();
      expect(fit.gamification, isTrue);
    });

    test('help answers only point to settings rows focus mode shows', () {
      for (final lang in ['de', 'en']) {
        setAppLanguage(lang);
        final rows = const SettingsScreen().searchRows.toSet();
        for (final h in helpTopics()) {
          if (h.section == null) continue;
          final ok = h.row == null ? rows.any((r) => r.$1 == h.section) : rows.contains((h.section!, h.row!));
          expect(ok, isTrue, reason: '${h.id} → ${h.section} › ${h.row}');
        }
      }
      expect(helpTopics().any((h) => h.id == 'import'), isFalse);
    });

    test('the snapshot survives saving and loading', () {
      final json = fit.exportJson();
      fit.resetAllData();
      fit.importJson(json);
      fit.setCoachMode(false);
      expect(fit.gamification, isTrue);
      expect(fit.aiOn, isTrue);
    });
  });

  group('nutrition', () {
    setUp(() async {
      fit.coachStartup();
      await fit.ensureCoachFood();
    });

    test('goals, steps, coach foods and recipes are installed once', () async {
      expect(fit.nutritionGoals.kcal, kCoachKcal);
      expect(fit.nutritionGoals.protein, kCoachProtein);
      expect(fit.nutritionGoals.fat, kCoachFat);
      expect(fit.stepsGoal, kCoachSteps);
      for (final f in kCoachFoods) {
        expect(fit.foods.any((x) => x.id == f.id), isTrue, reason: f.id);
      }
      expect(fit.recipes.where((r) => r.id.startsWith(kCoachRecipePrefix)).length, kCoachRecipes.length);

      fit.nutritionGoals = fit.nutritionGoals.copyWith(kcal: 2200);
      await fit.ensureCoachFood();
      expect(fit.nutritionGoals.kcal, 2200);
    });

    test('recipe macros come from the food database', () {
      for (final r in kCoachRecipes) {
        expect(fit.coachRecipeItems(r).length, r.items.length, reason: r.id);
        expect(fit.coachRecipeMacros(r).protein, greaterThanOrEqualTo(30), reason: r.id);
      }
    });

    test('logging a recipe adds every ingredient today; undo removes them', () {
      final before = fit.entriesOn(DateTime.now()).length;
      final added = fit.logCoachRecipe(_recipe('porridge'));
      expect(added.length, _recipe('porridge').items.length);
      expect(fit.entriesOn(DateTime.now()).length, before + added.length);
      expect(added.every((e) => e.meal == Meal.breakfast), isTrue);
      fit.undoCoachLog(added);
      expect(fit.entriesOn(DateTime.now()).length, before);
    });

    test('favourites toggle and keep their order', () {
      fit.toggleCoachFavorite(_recipe('shakshuka'));
      fit.toggleCoachFavorite(_recipe('porridge'));
      expect([for (final r in fit.coachFavorites) r.id], ['shakshuka', 'porridge']);
      fit.toggleCoachFavorite(_recipe('shakshuka'));
      expect([for (final r in fit.coachFavorites) r.id], ['porridge']);
    });
  });

  group('calorie suggestion', () {
    setUp(() async {
      fit.coachStartup();
      await fit.ensureCoachFood();
    });

    void weights(double perWeek) {
      for (var i = 28; i >= 0; i--) {
        fit.bodyweight.add(BodyweightEntry(_ago(i, 7), 98 + perWeek * (28 - i) / 7));
      }
      fit.coachDataChanged();
    }

    test('no weigh-ins: nothing to suggest', () {
      expect(fit.coachKcalSuggestion, isNull);
    });

    test('stalled weight: accept lowers the goal and recomputes carbs', () {
      weights(0);
      final s = fit.coachKcalSuggestion!;
      expect(s.move, KcalMove.lower);
      expect(s.to, 2300);
      fit.answerKcalSuggestion(accept: true);
      expect(fit.nutritionGoals.kcal, 2300);
      expect(fit.nutritionGoals.protein, kCoachProtein);
      expect(fit.nutritionGoals.carbs, coachCarbsFor(2300));
      expect(fit.coachKcalSuggestion, isNull, reason: '14 days quiet after an answer');
    });

    test('not now keeps the goal and waits 14 days', () {
      weights(-1.5);
      expect(fit.coachKcalSuggestion!.move, KcalMove.raise);
      fit.answerKcalSuggestion(accept: false);
      expect(fit.nutritionGoals.kcal, kCoachKcal);
      expect(fit.coachKcalSuggestion, isNull);
      fit.kcalAnsweredOn = DateTime.now().subtract(const Duration(days: 15));
      expect(fit.coachKcalSuggestion, isNotNull);
    });
  });

  group('plans', () {
    setUp(() => fit.coachStartup());

    Routine? routine(String id) => fit.routines.where((r) => r.id == id).firstOrNull;

    test('switching to C/D archives A/B and keeps the history', () {
      _workout('coach-a', 3);
      _workout('coach-b', 1);
      fit.switchCoachPlan('cd');
      expect(fit.coachPlan.id, 'cd');
      expect(fit.rotationIds, ['coach-c', 'coach-d']);
      expect(fit.coachNextRoutine?.id, 'coach-c');
      expect(routine('coach-a')!.archived, isTrue);
      expect(routine('coach-c')!.archived, isFalse);
      expect(fit.sessions.length, 2);
      expect(fit.coachWeekNow, 1, reason: 'a new plan starts with a calibration week');
    });

    test('an installed older plan version is updated at start, history stays', () {
      _workout('coach-b', 2);
      fit.coachPlanVersion = 1;
      routine('coach-b')!.exerciseIds.add('stair-climber');
      fit.ensureCoachPlan();
      expect(fit.coachPlanVersion, kCoachPlanAB.version);
      expect(routine('coach-b')!.exerciseIds.last, 'cycling');
      expect(routine('coach-b')!.exerciseIds, isNot(contains('stair-climber')));
      expect(fit.sessions.length, 1);
      expect(fit.coachNextRoutine?.id, 'coach-a');
    });

    test('upper/lower has four workouts; switching back revives A/B', () {
      fit.switchCoachPlan('ul');
      expect(fit.rotationIds, ['coach-o1', 'coach-u1', 'coach-o2', 'coach-u2']);
      expect(fit.coachPlan.perWeek, 4);
      fit.switchCoachPlan('ab');
      expect(routine('coach-a')!.archived, isFalse);
      expect(routine('coach-o1')!.archived, isTrue);
      expect(fit.rotationIds, ['coach-a', 'coach-b']);
    });

    test('the plan hint shows from week 9 and can be put off for 14 days', () {
      _workout('coach-a', 20);
      expect(fit.coachPlanHintDue, isFalse);
      _workout('coach-a', 9 * 7);
      expect(fit.coachPlanHintDue, isTrue);
      fit.dismissPlanHint();
      expect(fit.coachPlanHintDue, isFalse);
      fit.switchCoachPlan('cd');
      fit.planHintDismissedOn = null;
      expect(fit.coachPlanHintDue, isFalse, reason: 'week 1 on the new plan');
    });
  });

  group('weekly report', () {
    setUp(() => fit.coachStartup());

    test('counts workouts, compares weight and finds heavier lifts', () {
      final week = fit.weekStartOf(DateTime.now());
      final daysIn = DateTime.now().difference(week).inDays;
      _workout('coach-a', daysIn + 3, kg: 50);
      _workout('coach-b', daysIn, kg: 55);
      fit.bodyweight
        ..add(BodyweightEntry(week.subtract(const Duration(days: 3)), 98))
        ..add(BodyweightEntry(week.add(const Duration(hours: 7)), 97.4));
      fit.coachDataChanged();
      final r = fit.coachWeekReport(week);
      expect(r.workouts, 1);
      expect(r.goal, 3);
      expect(r.weight, closeTo(-0.6, 0.001));
      expect(r.gains.single.from, 50);
      expect(r.gains.single.to, 55);
    });
  });
}
