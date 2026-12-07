// Coach nutrition data: goals, the foods GymMane's library lacks and the
// recipe pack (briefing 4.5).
//
// Recipes are pescetarian (plants, eggs, fish), completely lactose-free and
// have at least 30 g protein per portion; test/coach_food_test.dart checks
// both against the food database. Amounts are raw weights for one portion.

import '../models/nutrition.dart';

/// Daily goals from the briefing: 2,400-2,500 kcal, 160 g protein.
const int kCoachKcal = 2450;
const int kCoachProtein = 160;
const int kCoachFat = 75;
const int kCoachSteps = 8000;

/// Carbs fill the rest of the energy goal.
int coachCarbsFor(int kcal, {int protein = kCoachProtein, int fat = kCoachFat}) {
  final c = ((kcal - protein * 4 - fat * 9) / 4).round();
  return c < 0 ? 0 : c;
}

/// Bump when the foods or recipes change so installed apps pick them up.
const int kCoachFoodVersion = 1;

const String kCoachFoodPrefix = 'coach-f-';
const String kCoachRecipePrefix = 'coach-r-';

// --- Foods the library lacks ----------------------------------------------------

/// Typical values per 100 g. Products differ, so every one stays editable
/// under "Meine Lebensmittel".
const List<FoodItem> kCoachFoods = [
  FoodItem(
    id: '${kCoachFoodPrefix}protein',
    name: 'Veganes Proteinpulver (Erbse/Reis)',
    grams: 100,
    cat: FoodCat.pantry,
    macros: Macros(kcal: 380, protein: 75, carbs: 6, fat: 7, fiber: 3, sugar: 2, sodium: 900),
  ),
  FoodItem(
    id: '${kCoachFoodPrefix}soyskyr',
    name: 'Soja-Skyr natur (pflanzlich)',
    grams: 100,
    cat: FoodCat.legume,
    macros: Macros(kcal: 70, protein: 10, carbs: 3.5, fat: 2, fiber: 1, sugar: 2, sodium: 40),
  ),
  FoodItem(
    id: '${kCoachFoodPrefix}seitan',
    name: 'Seitan (fertig)',
    grams: 100,
    cat: FoodCat.legume,
    macros: Macros(kcal: 145, protein: 25, carbs: 6, fat: 2, fiber: 1, sugar: 1, sodium: 600),
  ),
  FoodItem(
    id: '${kCoachFoodPrefix}soyyog',
    name: 'Sojajoghurt natur ungesüßt',
    grams: 100,
    cat: FoodCat.legume,
    macros: Macros(kcal: 50, protein: 4, carbs: 2, fat: 2.3, fiber: 1, sugar: 0.5, sodium: 30),
  ),
];

// --- Recipes ------------------------------------------------------------------------

enum RecipeCat { breakfast, main, snack }

/// One ingredient: a library slug (`a:` is added) or a coach food id, in grams.
class CoachIngredient {
  const CoachIngredient(this.food, this.grams);
  final String food;
  final double grams;

  String get foodId => food.startsWith(kCoachFoodPrefix) ? food : '$kLibraryPrefix$food';
}

class CoachRecipe {
  const CoachRecipe({
    required this.id,
    required this.name,
    required this.cat,
    required this.minutes,
    required this.items,
    required this.steps,
  });

  final String id;
  final String name;
  final RecipeCat cat;
  final int minutes;
  final List<CoachIngredient> items;
  final List<String> steps;

  String get recipeId => '$kCoachRecipePrefix$id';
}

const _protein = '${kCoachFoodPrefix}protein';
const _soySkyr = '${kCoachFoodPrefix}soyskyr';
const _seitan = '${kCoachFoodPrefix}seitan';
const _soyYog = '${kCoachFoodPrefix}soyyog';

const List<CoachRecipe> kCoachRecipes = [
  // Breakfast
  CoachRecipe(
    id: 'porridge',
    name: 'Protein-Porridge mit Beeren',
    cat: RecipeCat.breakfast,
    minutes: 8,
    items: [
      CoachIngredient('rolled-oats', 60),
      CoachIngredient('soy-milk', 250),
      CoachIngredient(_protein, 30),
      CoachIngredient('frozen-mixed-berries', 100),
      CoachIngredient('chia-seed', 10),
    ],
    steps: [
      'Haferflocken mit Sojadrink aufkochen und 3–4 min köcheln lassen.',
      'Vom Herd nehmen, Proteinpulver und Chiasamen einrühren.',
      'Beeren drauf (TK-Beeren kurz mitwärmen).',
    ],
  ),
  CoachRecipe(
    id: 'tofu-scramble',
    name: 'Tofu-Rührei mit Vollkornbrot',
    cat: RecipeCat.breakfast,
    minutes: 12,
    items: [
      CoachIngredient('tofu', 200),
      CoachIngredient('baby-spinach', 50),
      CoachIngredient('cherry-tomato', 100),
      CoachIngredient('olive-oil', 5),
      CoachIngredient('whole-wheat-bread', 80),
    ],
    steps: [
      'Tofu mit der Gabel zerdrücken und im Öl 5 min anbraten.',
      'Mit Kurkuma, Salz, Pfeffer und etwas Kala Namak würzen.',
      'Spinat und halbierte Tomaten 1 min mitbraten, mit Brot servieren.',
    ],
  ),
  CoachRecipe(
    id: 'eggs-salmon',
    name: 'Rührei mit Räucherlachs',
    cat: RecipeCat.breakfast,
    minutes: 8,
    items: [
      CoachIngredient('egg', 150),
      CoachIngredient('smoked-salmon', 50),
      CoachIngredient('whole-wheat-bread', 60),
      CoachIngredient('olive-oil', 5),
    ],
    steps: [
      '3 Eier verquirlen, salzen und pfeffern.',
      'Bei mittlerer Hitze im Öl langsam stocken lassen.',
      'Mit Räucherlachs und Schnittlauch auf dem Brot servieren.',
    ],
  ),
  CoachRecipe(
    id: 'skyr-bowl',
    name: 'Soja-Skyr-Bowl mit Nüssen',
    cat: RecipeCat.breakfast,
    minutes: 3,
    items: [
      CoachIngredient(_soySkyr, 250),
      CoachIngredient(_protein, 15),
      CoachIngredient('rolled-oats', 30),
      CoachIngredient('walnuts', 15),
      CoachIngredient('blueberry', 100),
    ],
    steps: [
      'Proteinpulver in den Soja-Skyr rühren.',
      'Haferflocken, Heidelbeeren und gehackte Walnüsse drüber.',
    ],
  ),
  CoachRecipe(
    id: 'omelette',
    name: 'Gemüse-Omelett mit Eiklar',
    cat: RecipeCat.breakfast,
    minutes: 12,
    items: [
      CoachIngredient('egg', 100),
      CoachIngredient('egg-white', 165),
      CoachIngredient('red-bell-pepper', 100),
      CoachIngredient('white-mushroom', 100),
      CoachIngredient('olive-oil', 5),
      CoachIngredient('whole-wheat-bread', 60),
    ],
    steps: [
      'Paprika und Champignons klein schneiden und im Öl 4 min anbraten.',
      '2 Eier und 5 Eiklar (oder 165 ml Eiklar aus dem Tetrapak) verquirlen, würzen.',
      'Über das Gemüse gießen, Deckel drauf, 3–4 min stocken lassen. Mit Brot essen.',
    ],
  ),
  CoachRecipe(
    id: 'banana-shake',
    name: 'Bananen-Hafer-Shake',
    cat: RecipeCat.breakfast,
    minutes: 3,
    items: [
      CoachIngredient('soy-milk', 300),
      CoachIngredient(_protein, 30),
      CoachIngredient('banana', 120),
      CoachIngredient('rolled-oats', 40),
      CoachIngredient('peanut-butter', 15),
    ],
    steps: [
      'Alles in den Mixer und 30 s fein mixen.',
      'Gut fürs Frühstück unterwegs oder nach dem Training.',
    ],
  ),

  // Lunch and dinner
  CoachRecipe(
    id: 'salmon-potatoes',
    name: 'Lachs mit Ofenkartoffeln und Brokkoli',
    cat: RecipeCat.main,
    minutes: 35,
    items: [
      CoachIngredient('salmon', 150),
      CoachIngredient('potato', 300),
      CoachIngredient('broccoli', 200),
      CoachIngredient('olive-oil', 10),
    ],
    steps: [
      'Kartoffeln vierteln, mit der Hälfte vom Öl, Salz und Rosmarin mischen, 30 min bei 200 °C backen.',
      'Nach 15 min Lachs und Brokkoli mit dem restlichen Öl dazulegen.',
      'Mit Zitrone servieren.',
    ],
  ),
  CoachRecipe(
    id: 'lentil-bolognese',
    name: 'Linsen-Bolognese mit Vollkornnudeln',
    cat: RecipeCat.main,
    minutes: 25,
    items: [
      CoachIngredient('dry-whole-wheat-pasta', 75),
      CoachIngredient('lentils', 60),
      CoachIngredient('tvp', 25),
      CoachIngredient('crushed-tomatoes', 200),
      CoachIngredient('onion', 50),
      CoachIngredient('carrot', 50),
      CoachIngredient('olive-oil', 5),
    ],
    steps: [
      'Zwiebel und Karotte fein würfeln, im Öl 3 min anschwitzen.',
      'Rote Linsen, Sojaschnetzel, passierte Tomaten und 200 ml Wasser dazu, 15 min köcheln.',
      'Mit Oregano, Salz und Pfeffer abschmecken, über die Nudeln geben.',
    ],
  ),
  CoachRecipe(
    id: 'tofu-stirfry',
    name: 'Tofu-Gemüse-Pfanne mit Reis',
    cat: RecipeCat.main,
    minutes: 25,
    items: [
      CoachIngredient('tofu', 200),
      CoachIngredient('rice', 70),
      CoachIngredient('broccoli', 150),
      CoachIngredient('red-bell-pepper', 100),
      CoachIngredient('soy-sauce', 15),
      CoachIngredient('sesame-oil', 10),
    ],
    steps: [
      'Reis kochen. Tofu würfeln, trocken tupfen und im Öl knusprig braten.',
      'Brokkoli und Paprika dazu, 4–5 min bissfest braten.',
      'Mit Sojasoße ablöschen, mit Ingwer oder Chili würzen.',
    ],
  ),
  CoachRecipe(
    id: 'tuna-salad',
    name: 'Thunfisch-Kichererbsen-Salat',
    cat: RecipeCat.main,
    minutes: 10,
    items: [
      CoachIngredient('canned-tuna-water', 150),
      CoachIngredient('canned-chickpeas', 160),
      CoachIngredient('cucumber', 150),
      CoachIngredient('cherry-tomato', 150),
      CoachIngredient('red-onion', 30),
      CoachIngredient('olive-oil', 10),
      CoachIngredient('lemon-juice', 15),
    ],
    steps: [
      'Kichererbsen abspülen, Gemüse klein schneiden.',
      'Thunfisch abtropfen und zerpflücken.',
      'Mit Öl, Zitronensaft, Salz und Pfeffer anmachen. Hält sich gut als Meal Prep.',
    ],
  ),
  CoachRecipe(
    id: 'seitan-gyros',
    name: 'Seitan-Gyros mit Pita',
    cat: RecipeCat.main,
    minutes: 15,
    items: [
      CoachIngredient(_seitan, 150),
      CoachIngredient('pita-bread', 80),
      CoachIngredient(_soyYog, 100),
      CoachIngredient('cucumber', 80),
      CoachIngredient('red-onion', 30),
      CoachIngredient('lettuce', 50),
      CoachIngredient('olive-oil', 10),
    ],
    steps: [
      'Seitan in dünne Streifen schneiden, mit Gyros-Gewürz im Öl scharf anbraten.',
      'Für das Tzatziki Gurke raspeln, mit Sojajoghurt, Knoblauch und Salz mischen.',
      'Pita aufbacken, mit Salat, Zwiebel, Seitan und Tzatziki füllen.',
    ],
  ),
  CoachRecipe(
    id: 'tempeh-bowl',
    name: 'Tempeh-Bowl mit Quinoa und Edamame',
    cat: RecipeCat.main,
    minutes: 20,
    items: [
      CoachIngredient('tempeh', 120),
      CoachIngredient('quinoa', 60),
      CoachIngredient('edamame', 100),
      CoachIngredient('carrot', 70),
      CoachIngredient('soy-sauce', 15),
      CoachIngredient('sesame-oil', 5),
      CoachIngredient('spring-onion', 20),
    ],
    steps: [
      'Quinoa 15 min kochen, Edamame die letzten 4 min mitkochen.',
      'Tempeh in Scheiben schneiden, im Öl goldbraun braten, mit Sojasoße ablöschen.',
      'Mit geraspelter Karotte und Frühlingszwiebel in einer Schüssel anrichten.',
    ],
  ),
  CoachRecipe(
    id: 'cod-sweet-potato',
    name: 'Kabeljau mit Süßkartoffel',
    cat: RecipeCat.main,
    minutes: 30,
    items: [
      CoachIngredient('cod', 200),
      CoachIngredient('sweet-potato', 250),
      CoachIngredient('green-bean', 200),
      CoachIngredient('olive-oil', 10),
    ],
    steps: [
      'Süßkartoffel in Spalten schneiden, mit der Hälfte vom Öl 25 min bei 200 °C backen.',
      'Kabeljau salzen, im restlichen Öl 3 min pro Seite braten.',
      'Bohnen 6 min in Salzwasser kochen.',
    ],
  ),
  CoachRecipe(
    id: 'chickpea-curry',
    name: 'Kichererbsen-Tofu-Curry',
    cat: RecipeCat.main,
    minutes: 25,
    items: [
      CoachIngredient('canned-chickpeas', 160),
      CoachIngredient('tofu', 150),
      CoachIngredient('frozen-spinach', 150),
      CoachIngredient('crushed-tomatoes', 150),
      CoachIngredient('canned-coconut-milk', 50),
      CoachIngredient('onion', 50),
      CoachIngredient('curry-powder', 5),
    ],
    steps: [
      'Zwiebel anschwitzen, Currypulver 30 s mitrösten.',
      'Tomaten, Kokosmilch, Spinat und gewürfelten Tofu dazu, 10 min köcheln.',
      'Kichererbsen dazu, 5 min ziehen lassen. Mit Salz und Zitrone abschmecken.',
    ],
  ),
  CoachRecipe(
    id: 'shakshuka',
    name: 'Shakshuka mit weißen Bohnen',
    cat: RecipeCat.main,
    minutes: 25,
    items: [
      CoachIngredient('egg', 150),
      CoachIngredient('crushed-tomatoes', 250),
      CoachIngredient('red-bell-pepper', 100),
      CoachIngredient('onion', 50),
      CoachIngredient('canned-white-beans', 180),
      CoachIngredient('olive-oil', 10),
    ],
    steps: [
      'Zwiebel und Paprika im Öl 5 min weich braten, mit Kreuzkümmel und Paprikapulver würzen.',
      'Tomaten und Bohnen dazu, 8 min köcheln.',
      '3 Mulden machen, Eier hineinschlagen, zugedeckt 6–8 min stocken lassen.',
    ],
  ),
  CoachRecipe(
    id: 'poke-bowl',
    name: 'Lachs-Poke-Bowl',
    cat: RecipeCat.main,
    minutes: 20,
    items: [
      CoachIngredient('salmon', 120),
      CoachIngredient('rice', 70),
      CoachIngredient('edamame', 100),
      CoachIngredient('cucumber', 100),
      CoachIngredient('avocado', 50),
      CoachIngredient('soy-sauce', 15),
    ],
    steps: [
      'Reis kochen und etwas abkühlen lassen.',
      'Lachs braten (oder Sushi-Qualität roh in Würfeln).',
      'Mit Edamame, Gurke und Avocado anrichten, Sojasoße drüber.',
    ],
  ),

  // Snacks
  CoachRecipe(
    id: 'protein-shake',
    name: 'Protein-Shake mit Sojadrink',
    cat: RecipeCat.snack,
    minutes: 1,
    items: [
      CoachIngredient('soy-milk', 300),
      CoachIngredient(_protein, 30),
    ],
    steps: ['Im Shaker 20 s kräftig schütteln.'],
  ),
  CoachRecipe(
    id: 'skyr-berries',
    name: 'Soja-Skyr mit Beeren',
    cat: RecipeCat.snack,
    minutes: 2,
    items: [
      CoachIngredient(_soySkyr, 200),
      CoachIngredient(_protein, 15),
      CoachIngredient('frozen-mixed-berries', 100),
    ],
    steps: ['Proteinpulver einrühren, Beeren drauf.'],
  ),
  CoachRecipe(
    id: 'egg-box',
    name: 'Eier-Snackbox mit Edamame',
    cat: RecipeCat.snack,
    minutes: 12,
    items: [
      CoachIngredient('egg', 150),
      CoachIngredient('edamame', 100),
      CoachIngredient('cherry-tomato', 100),
    ],
    steps: [
      '3 Eier 9 min hart kochen, Edamame 4 min mitkochen.',
      'Mit Tomaten in eine Box packen, salzen. Hält 3 Tage im Kühlschrank.',
    ],
  ),
  CoachRecipe(
    id: 'tuna-ricecakes',
    name: 'Thunfisch-Reiswaffeln',
    cat: RecipeCat.snack,
    minutes: 5,
    items: [
      CoachIngredient('tuna-in-oil', 120),
      CoachIngredient('rice-cakes', 36),
      CoachIngredient('mustard', 10),
      CoachIngredient('cucumber', 50),
    ],
    steps: [
      'Thunfisch gut abtropfen und mit Senf vermischen.',
      'Auf 4 Reiswaffeln verteilen, Gurkenscheiben drauf.',
    ],
  ),
];

CoachRecipe? coachRecipeById(String recipeId) {
  for (final r in kCoachRecipes) {
    if (r.recipeId == recipeId || r.id == recipeId) return r;
  }
  return null;
}

/// Meal slot a recipe category is logged into by default.
Meal mealForRecipe(RecipeCat cat, int hour) => switch (cat) {
      RecipeCat.breakfast => Meal.breakfast,
      RecipeCat.snack => Meal.snacks,
      RecipeCat.main => hour < 16 ? Meal.lunch : Meal.dinner,
    };
