import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/coach/catalog_de.dart';
import 'package:gymmane/coach/coach_food.dart';
import 'package:gymmane/coach/coach_plan.dart';
import 'package:gymmane/coach/coach_texts.dart';
import 'package:gymmane/coach/exercise_tips_de.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Library foods in the "dairy" category that are plant drinks.
const _plantDrinks = {'a:soy-milk'};

/// Words that mark a dairy product in a food id.
final _dairyWords = RegExp(r'milk|cheese|yog|quark|skyr|cream|butter|whey|kefir|curd|ricotta|mozzarella|feta');

/// Ids with one of those words that are not dairy.
const _notDairy = {'a:soy-milk', 'a:canned-coconut-milk', 'a:peanut-butter'};

Macros _per100(String foodId) {
  for (final f in kCoachFoods) {
    if (f.id == foodId) return f.macros;
  }
  return FoodLibrary.byId(foodId)!.per100;
}

Macros _macros(CoachRecipe r) => r.items.fold(Macros.zero, (sum, i) => sum + _per100(i.foodId) * (i.grams / 100));

void main() {
  setUpAll(() => FoodLibrary.parse(File('assets/data/foods.tsv').readAsStringSync()));

  group('recipes', () {
    test('20 recipes with unique ids, steps and a sane cooking time', () {
      expect(kCoachRecipes.length, 20);
      expect({for (final r in kCoachRecipes) r.id}.length, kCoachRecipes.length);
      for (final r in kCoachRecipes) {
        expect(r.steps, isNotEmpty, reason: r.id);
        expect(r.items.length, greaterThanOrEqualTo(2), reason: r.id);
        expect(r.minutes, inInclusiveRange(1, 40), reason: r.id);
      }
      expect(kCoachRecipes.where((r) => r.cat == RecipeCat.breakfast).length, greaterThanOrEqualTo(5));
      expect(kCoachRecipes.where((r) => r.cat == RecipeCat.main).length, greaterThanOrEqualTo(8));
      expect(kCoachRecipes.where((r) => r.cat == RecipeCat.snack).length, greaterThanOrEqualTo(3));
    });

    test('every ingredient exists in the food database', () {
      for (final r in kCoachRecipes) {
        for (final i in r.items) {
          final known = i.food.startsWith(kCoachFoodPrefix)
              ? kCoachFoods.any((f) => f.id == i.foodId)
              : FoodLibrary.byId(i.foodId) != null;
          expect(known, isTrue, reason: '${r.id}: ${i.food}');
          expect(i.grams, greaterThan(0), reason: '${r.id}: ${i.food}');
        }
      }
    });

    test('at least 30 g protein per portion', () {
      for (final r in kCoachRecipes) {
        expect(_macros(r).protein, greaterThanOrEqualTo(30), reason: r.id);
      }
    });

    test('a main meal stays below 900 kcal, a snack below 450', () {
      for (final r in kCoachRecipes) {
        final limit = r.cat == RecipeCat.snack ? 450 : 900;
        expect(_macros(r).kcal, lessThan(limit), reason: r.id);
      }
    });

    test('lactose-free: no dairy except plant drinks', () {
      for (final r in kCoachRecipes) {
        for (final i in r.items) {
          if (i.food.startsWith(kCoachFoodPrefix)) continue;
          final f = FoodLibrary.byId(i.foodId)!;
          if (f.cat == FoodCat.dairy) expect(_plantDrinks, contains(i.foodId), reason: '${r.id}: ${i.food}');
          if (_dairyWords.hasMatch(i.food)) expect(_notDairy, contains(i.foodId), reason: '${r.id}: ${i.food}');
        }
      }
    });

    test('pescetarian: no meat', () {
      for (final r in kCoachRecipes) {
        for (final i in r.items) {
          if (i.food.startsWith(kCoachFoodPrefix)) continue;
          expect(FoodLibrary.byId(i.foodId)!.cat, isNot(FoodCat.meat), reason: '${r.id}: ${i.food}');
        }
      }
    });

    test('main meals go to lunch before 16:00, to dinner after', () {
      expect(mealForRecipe(RecipeCat.main, 12), Meal.lunch);
      expect(mealForRecipe(RecipeCat.main, 18), Meal.dinner);
      expect(mealForRecipe(RecipeCat.breakfast, 18), Meal.breakfast);
      expect(mealForRecipe(RecipeCat.snack, 10), Meal.snacks);
    });

    test('session length reads as hours and minutes', () {
      expect(CoachText.duration(47), 'ca. 45 min');
      expect(CoachText.duration(98), 'ca. 1:40 h');
      expect(CoachText.duration(60), 'ca. 1:00 h');
    });

    test('goals: carbs fill the rest of the calories', () {
      expect(coachCarbsFor(kCoachKcal), 284); // (2450 - 640 - 675) / 4
      expect(coachCarbsFor(2300), 246);
    });
  });

  group('plans', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
    });

    test('three plans with unique workout ids', () {
      expect([for (final p in kCoachPlans) p.id], ['ab', 'cd', 'ul']);
      final ids = [for (final p in kCoachPlans) for (final w in p.workouts) w.id];
      expect(ids.toSet().length, ids.length);
      expect(kCoachPlanUL.perWeek, 4);
      expect(coachPlanById('nope').id, 'ab');
    });

    for (final plan in kCoachPlans) {
      test('${plan.id}: every exercise exists, with a German name and tips', () {
        for (final w in plan.workouts) {
          expect({for (final s in w.slots) s.id}.length, w.slots.length, reason: w.id);
          for (final s in w.slots) {
            for (final id in [s.exercise, ...s.alternatives]) {
              // Custom exercises are installed with the plan; the rest is catalogue.
              final custom = kCoachCustomExercises.any((e) => e.id == id);
              expect(custom || fit.exerciseById(id) != null, isTrue, reason: '${w.id}: $id');
              expect(custom || kExerciseNameDe.containsKey(id), isTrue, reason: 'German name for $id');
            }
            final tips = kCoachTipsDe[s.exercise];
            if (s.mode == SlotMode.weight) {
              expect(tips, isNotNull, reason: 'tips for ${s.exercise}');
              expect(tips!.tips, isNotEmpty, reason: s.exercise);
              expect(kExerciseStepsDe[s.exercise], isNotNull, reason: 'steps for ${s.exercise}');
            }
          }
        }
      });

      test('${plan.id}: sets, ranges and rest make sense', () {
        for (final s in plan.slots) {
          expect(s.sets, inInclusiveRange(1, 5), reason: s.id);
          expect(s.rest, inInclusiveRange(0, 240), reason: s.id);
          if (s.mode == SlotMode.weight) {
            expect(s.low, greaterThan(0), reason: s.id);
            expect(s.high, greaterThan(s.low), reason: s.id);
            expect(s.step.kg, greaterThan(0), reason: s.id);
          } else {
            expect(s.seconds, greaterThan(0), reason: s.id);
          }
        }
        // The user has about 2 hours per visit (warm-up, strength, cardio).
        for (final w in plan.workouts) {
          expect(w.minutes, inInclusiveRange(60, 110), reason: '${w.id}: ${w.minutes} min');
          expect(w.slots.last.mode, SlotMode.cardio, reason: '${w.id}: cardio comes last');
        }
        // A superset needs a partner after it.
        for (final w in plan.workouts) {
          expect(w.slots.last.supersetWithNext, isFalse, reason: w.id);
        }
      });
    }
  });
}
