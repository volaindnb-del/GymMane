// German UI texts for the coach features (Austrian German, "du").
//
// The coach is built for one German-speaking user, so these strings live here
// instead of in GymMane's 22 ARB files. That keeps upstream merges clean.

import '../l10n/l10n.dart';
import 'coach_rules.dart';

/// Nouns in GymMane's all-caps German labels. GymMane's `titleCase` lowercases
/// everything after the first letter, which turns "DIESE WOCHE" into
/// "Diese woche"; German nouns keep their capital.
const Set<String> _germanNouns = {
  'Woche', 'Fokus', 'Training', 'Übung', 'Gang', 'Satz', 'Mal', 'Körpergewicht', 'Rekorde',
  'Rekord', 'Orte', 'Notiz', 'Fotos', 'Video', 'Tage', 'Serie', 'Pause', 'Trainingsplan',
  'Trainingspläne', 'Profil', 'Gewicht', 'Wiederholungen', 'Seite', 'Zeit', 'Änderungen',
  'Stufe', 'Portion', 'Shake', 'Bericht', 'Trainingsbericht',
};

/// Fixes the case of a title-cased German label: nouns get their capital back
/// and single letters (the L/R in "WDH. L") stay upper case.
String coachGermanCase(String s) {
  if (!t.localeName.startsWith('de')) return s;
  final words = s.split(' ');
  for (var i = 1; i < words.length; i++) {
    final w = words[i];
    if (w.isEmpty) continue;
    final cap = w[0].toUpperCase() + w.substring(1);
    if (w.length == 1 || _germanNouns.contains(cap)) words[i] = cap;
  }
  return words.join(' ');
}

abstract final class CoachText {
  static const appName = 'Coach';

  // Today screen
  static const nextWorkout = 'NÄCHSTES TRAINING';
  static String start(String name) => '$name starten';
  static const warmup = 'Aufwärmen: 5 min Rad, dann pro Übung 1 leichter Satz (50 %).';
  static const weighIn = 'Gewicht eintragen';
  static const weighInHint = 'Am besten morgens, nach dem WC, vor dem Frühstück.';
  static const weighSave = 'Speichern';
  static const kcal = 'Kalorien';
  static const protein = 'Protein';
  static const doneToday = 'Heute erledigt';

  // Reminders
  static String trainReminderBody(String next) => '3 Tage ohne Training. Heute passt $next gut.';

  static String situation(Situation s, {required String next, int week = 1}) => switch (s) {
        Situation.firstTime => 'Los geht’s mit $next. Woche 1 heißt: Gewichte finden, nicht Rekorde jagen.',
        Situation.doneToday => 'Training erledigt. Jetzt zählen Essen, Schritte und Schlaf.',
        Situation.tooSoon =>
          'Dein letztes Training ist keine 24 h her. Heute besser Cardio oder Spazieren. Trainieren geht trotzdem.',
        Situation.comeback => 'Willkommen zurück! Heute sind alle Gewichte 10 % leichter, damit du sauber reinkommst.',
        Situation.deloadWeek => 'Deload-Woche: weniger Sätze, leichteres Gewicht. So erholt sich dein Körper und wird stärker.',
        Situation.calibration =>
          'Woche 1: Wähle Gewichte, bei denen du noch etwa 3 Wiederholungen übrig hättest.',
        Situation.ready => 'Heute ist $next dran. Hör 1–2 Wiederholungen vor dem Versagen auf.',
      };

  // Session
  static const busy = 'Gerät besetzt';
  static const backToMain = 'Zurück zur Hauptübung';
  static const lastTime = 'Letztes Mal';
  static const goalToday = 'Heute Ziel';
  static const startWeightTitle = 'Startgewicht finden';
  static const startWeightHint =
      'Wähle ein Gewicht, bei dem du nach dem letzten Satz noch etwa 3 Wiederholungen übrig hättest.';
  static const startWeightButton = 'Startgewicht eingeben';
  static const effortWeek1 = 'Woche 1: Lass bei jedem Satz noch ca. 3 Wiederholungen übrig.';
  static const effortLater = 'Hör 1–2 Wiederholungen vor dem Versagen auf.';
  static const comebackBanner = 'Willkommen zurück: heute 10 % leichter.';
  static const effortTitle = 'Wie war der Satz?';
  static const effortEasy = 'leicht';
  static const effortOk = 'passt';
  static const effortHard = 'sehr schwer';
  static const effortClear = 'Keine Angabe';

  static String effortLabel(Effort e) => switch (e) {
        Effort.easy => effortEasy,
        Effort.ok => effortOk,
        Effort.hard => effortHard,
      };

  static String effortWhy(Effort e) => switch (e) {
        Effort.easy => '4 oder mehr Wiederholungen wären noch gegangen',
        Effort.ok => 'noch 1–3 Wiederholungen übrig',
        Effort.hard => 'keine Wiederholung mehr möglich',
      };

  // Progression reasons
  static const whyDoubleUp = 'alles leicht: zwei Stufen rauf';
  static String whyUnderTwice(int low) => '2× unter $low Wdh.: etwa 10 % leichter';

  // Summary
  static const nextTimeTitle = 'NÄCHSTES MAL';

  // Profile without a name of the user's own
  static const profileNoName = 'Dein Name';

  // Ending a workout with sets still open
  static const finishTitle = 'Training beenden?';
  static String finishBody(int open) =>
      'Noch ${open == 1 ? '1 Satz' : '$open Sätze'} offen. Erledigte Sätze werden gespeichert.';
  static const finishConfirm = 'Beenden';
  static const nextTimeNone = 'Gleiches Gewicht, Ziel: mehr Wiederholungen als heute.';

  // Exercise detail
  static const tipsTitle = 'TECHNIK-TIPPS';
  static const mistakesTitle = 'HÄUFIGE FEHLER';
  static const musclesPrimary = 'Hauptmuskel';
  static const musclesSecondary = 'Mitarbeitend';

  // About
  static const basedOn = 'Based on GymMane by InlitX';
  static const basedOnDe = 'Basiert auf GymMane von InlitX';
  static const licenseTitle = 'LIZENZEN';
  static const licenseCode = 'Code: GNU GPL v3 mit Zusatzbedingung (Namensnennung, § 7b).';
  static const licenseArt =
      'Übungsgrafiken: Workout Guide von Bryl Lim, Everkinetic und Open Exercise Art von Alex Mollard, '
      'jeweils CC BY-SA 4.0. Geometrie unverändert, für die App eingefärbt.';
  static const licenseFonts = 'Schriften: Nunito u. a. unter der SIL Open Font License.';
  static const sourceFork = 'Quellcode dieser Version';
  static const sourceUpstream = 'Original-Projekt';

  // Nutrition
  static const recipes = 'Rezepte';
  static const recipesHint = 'Pescetarisch, laktosefrei, mindestens 30 g Protein pro Portion.';
  static const recipeCatBreakfast = 'Frühstück';
  static const recipeCatMain = 'Mittag & Abend';
  static const recipeCatSnack = 'Snacks';
  static const ingredients = 'ZUTATEN (1 PORTION)';
  static const steps = 'SO GEHT’S';
  static const logRecipe = 'Als Mahlzeit eintragen';
  static String logged(String name) => '$name eingetragen';
  static const undo = 'Rückgängig';
  static const favorites = 'FAVORITEN';
  static const favoritesEmpty = 'Tipp: Markier ein Rezept mit dem Stern, dann trägst du es hier mit einem Tap ein.';
  static const allRecipes = 'Alle Rezepte';
  static String minutes(int m) => '$m min';
  static const kcalTitle = 'Kalorienziel anpassen?';
  static String kcalLower(double rate, int from, int to) =>
      'Dein 7-Tage-Schnitt ist in 2 Wochen nur um ${kg(-rate)} pro Woche gesunken. '
      'Vorschlag: Ziel von ${grouped(from)} auf ${grouped(to)} kcal senken.';
  static String kcalRaise(double rate, int from, int to) =>
      'Du nimmst gerade ${kg(-rate)} pro Woche ab, das ist schneller als gesund. '
      'Vorschlag: Ziel von ${grouped(from)} auf ${grouped(to)} kcal erhöhen.';
  static const kcalAccept = 'Übernehmen';
  static const kcalDismiss = 'Nicht jetzt';

  // Body
  static const weight = 'GEWICHT';
  static const weightTitle = 'Gewichtsverlauf';
  static const average7 = '7-Tage-Schnitt';
  static const perWeek = 'pro Woche';
  static const corridor = 'Zielbereich: 0,5–0,9 kg weniger pro Woche';
  static const weighIns = 'Einträge';
  static const onTrack = 'Im Zielbereich';
  static const tooSlow = 'Langsamer als geplant';
  static const tooFast = 'Schneller als geplant';
  static const notEnough = 'Noch zu wenig Einträge für einen Trend. Wieg dich ein paar Tage hintereinander.';
  static const weightRule = 'Gewicht schwankt täglich um 1–2 kg. Nur der Wochenschnitt zählt.';
  static String kg(double v) => '${v.toStringAsFixed(1).replaceAll('.', ',')} kg';
  /// "+0,4 kg", "−0,6 kg"; anything that rounds to 0,0 is "±0,0 kg".
  static String signedKg(double v) => v.abs() < 0.05 ? '±${kg(0)}' : '${v > 0 ? '+' : '−'}${kg(v.abs())}';

  // Weekly report
  static const weekThis = 'WOCHENBERICHT';
  static const weekLast = 'WOCHENBERICHT · LETZTE WOCHE';
  static String workouts(int n, int goal) => '$n von $goal Trainings';
  static const noGains = 'Noch keine neuen Gewichte. Sobald du steigerst, steht es hier.';

  // Plans
  static const planTitle = 'Trainingsplan';
  static String planWeek(int w) => 'Woche $w';
  static const planSwitch = 'Plan wechseln';
  static const planCurrent = 'Aktuell';
  static const planPick = 'Wählen';
  static String planHint(String plan, int weeks) =>
      'Du trainierst seit $weeks Wochen nach $plan. Zeit für neue Reize: Plan C wartet.';
  static const planHintShow = 'Pläne ansehen';
  static const planHintLater = 'Später';
  static const planSwitchNote =
      'Deine Verläufe und Rekorde bleiben. Übungen, die du schon kennst, starten mit deinem letzten Gewicht. '
      'Neue Übungen fragen nach einem Startgewicht.';
  static String planSwitched(String name) => 'Neuer Plan: $name';

  // Settings sheet
  static const settingsTitle = 'Coach';
  static const coachMode = 'Coach-Modus';
  static const coachModeHint = 'Führt dich durch den Plan und blendet aus, was du dafür nicht brauchst.';
  static const coachModeOff =
      'Aus: Alle GymMane-Bereiche sind wieder sichtbar, deine Schalter von vorher gelten wieder.';
  static const reminders = 'ERINNERUNGEN';
  static const remindWeigh = 'Gewicht';
  static const remindWeighHint = 'Täglich um 8:00, außer du hast dich schon gewogen';
  static const remindWaist = 'Bauchumfang';
  static const remindWaistHint = 'Sonntags um 9:00';
  static const remindPhotos = 'Fortschrittsfotos';
  static const remindPhotosHint = 'Alle 14 Tage';
  static const remindTrain = 'Training';
  static const remindTrainHint = 'Nach 3 Tagen ohne Training um 17:00';
  static const remindWeb = 'Erinnerungen kommen nur in der Handy-App.';
  static const more = 'MEHR';
  static const howTo = 'So funktioniert’s';

  /// "ca. 1:40 h" or "ca. 50 min".
  static String duration(int minutes) {
    final m = (minutes / 5).round() * 5;
    if (m < 60) return 'ca. $m min';
    return 'ca. ${m ~/ 60}:${(m % 60).toString().padLeft(2, '0')} h';
  }
  static const hidden = 'Ausgeblendet im Coach-Modus';
  static const hiddenList =
      'Level und Medaillen, Gym-Pass, Routen, Recovery, Rechner, Circuit-Timer, Importe aus anderen Apps, '
      'Strava-Export, Widgets, NFC, Sprachcoach, Puls, Schnappschüsse, Supersätze verknüpfen, Cluster- und Rest-Pause-Sätze, Check-in vor dem Training, '
      'Satz-Anpassung pro Muskel nach dem Training, KI-Funktionen, Supplements und Fasten.';

  // How it works (briefing 4.8); the cardio rule follows the running plan.
  static List<(String, String)> howToRules({required String cardio, String cardioStart = ''}) => [
    ('Du trainierst immer das Workout, das als Nächstes dran ist.', 'Verpasste Tage sind egal. Die App zeigt dir einfach das nächste.'),
    ('Woche 1: Gewichte finden.', 'Bei jedem Satz noch etwa 3 Wiederholungen übrig lassen.'),
    ('Ab Woche 2: 1–2 Wiederholungen vor dem Versagen aufhören.', 'So wirst du stärker, ohne dich zu verletzen.'),
    ('Alle Sätze am oberen Ende geschafft?', 'Nächstes Mal mehr Gewicht. Die App schlägt es dir vor.'),
    ('Technik geht immer vor Gewicht.', 'Lieber eine Stufe leichter und sauber.'),
    (
      'Erst Kraft, dann $cardio Cardio.',
      ['Locker bis zügig, du kannst dabei noch reden.', if (cardioStart.isNotEmpty) cardioStart].join(' '),
    ),
    ('Fettverlust passiert hauptsächlich über die Ernährung.', 'Kalorienziel und 160 g Protein sind dein größter Hebel.'),
    ('8.000–10.000 Schritte am Tag.', 'Spazieren zählt voll.'),
    ('Gewicht schwankt täglich um 1–2 kg.', 'Nur der Wochenschnitt zählt.'),
    ('Schmerzen (nicht Muskelbrennen): Alternative wählen.', 'Bei anhaltenden Beschwerden ärztlich abklären lassen.'),
  ];

  static String grouped(int v) {
    final s = v.abs().toString();
    final b = StringBuffer(v < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }
}
