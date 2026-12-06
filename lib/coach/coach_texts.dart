// German UI texts for the coach features (Austrian German, "du").
//
// The coach is built for one German-speaking user, so these strings live here
// instead of in GymMane's 22 ARB files. That keeps upstream merges clean.

import 'coach_rules.dart';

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
}
