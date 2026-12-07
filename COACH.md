# Coach (fork of GymMane)

Personal coaching layer on top of [GymMane](https://github.com/InlitX/GymMane)
by InlitX. Based on GymMane by InlitX. GPL-3.0 with the attribution term in
[ADDITIONAL_TERMS.md](ADDITIONAL_TERMS.md); exercise art CC BY-SA 4.0, see
[CREDITS.md](CREDITS.md).

## What the fork changes

All coach code lives in `lib/coach/`:

| File | Purpose |
|---|---|
| `coach_plan.dart` | Plans as data (A/B, C/D, upper/lower): slots, rep ranges, rest, load steps, alternatives, John Reed place |
| `coach_rules.dart` | Pure training decisions (rule 4 "twice under the range", rule 6 "all easy", weeks, today's situation) |
| `coach_body.dart` | Pure body decisions: 7-day average, weekly rate, calorie suggestion, weekly report numbers |
| `coach_food.dart` | Goals, the foods the library lacks, the 20-recipe pack |
| `coach_reminders.dart` | Weigh-in, waist and training reminders (plan is pure and tested; scheduling is Android/iOS only) |
| `coach_state.dart` | `CoachState` mixin, a `part` of `fit_state.dart`, applied last so it wraps upstream methods |
| `coach_core.dart` | The one export `fit_state.dart` imports |
| `coach_ui.dart` | Today panel, profile card, session hints, effort sheet, "next time" card, tips, licence card |
| `coach_sheets.dart` | Recipes, weight trend, coach settings, plan switch, "So funktioniert's" |
| `coach_demo.dart` | Test scenarios for the PC (debug builds only) |
| `coach_texts.dart` | German UI texts |
| `catalog_de.dart` | German names and instructions for every plan exercise |
| `exercise_tips_de.dart` | 3 technique tips and 1–2 common mistakes per plan exercise |

Every edit to an upstream file is a short hook marked `COACH`
(`git grep -n COACH -- lib android test`).

## Focus mode

Coach mode (on by default) hides what the plan does not need, without
deleting anything:

- Through GymMane's own switches: gamification, gym pass, routes, recovery,
  AI features, voice coach, NFC, heart rate, recommended exercises, check-in
  before training, supplement and fasting trackers. The user's values are kept
  in `focusKept` and restored when coach mode is turned off.
- Through `fit.coachHides(CoachHide.x)` hooks where GymMane has no switch:
  calculators, circuit timer, app imports, Strava export, widgets, gym
  snapshots ("Momente"), linking supersets and cluster/rest-pause sets.

Still visible: training diary, body map, progress, history, records,
measurements, progress photos, nutrition, steps, backup.

## Custom exercises (missing from the GymMane catalogue)

| Exercise | Id | Why |
|---|---|---|
| Latzug-Maschine | `coach-lat-machine` | Catalogue only has cable lat pulldowns |

## Testing on the PC

Double-click `Coach am PC starten.bat` one folder up. It runs
`flutter run -d web-server` on port 5050, waits until the app is compiled and
opens it as a phone-sized Chrome app window with its own profile
(`%LOCALAPPDATA%\Coach-PC-Test`), so test data survives restarts. After a code
change press `r` in the console, then F5 in the window (the web-server device
has no live reload). Two traps: `--web-browser-flag` values are split at commas
(`--window-size=480,1000` opened a tab for "1000" = 0.0.3.232), and Chrome
refuses port 5060.
Coach → "Testdaten" loads scenarios (4 weeks of history, too-fast loss,
trained late yesterday, 10-day break, 9 weeks on plan A/B, empty start).
Reminders and Health Connect only work in the phone app.

## Build

```powershell
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
```

Release signing reads `android/key.properties` (git-ignored). The keystore
lives outside the repo. App id `at.konfx.coach`, so it installs next to the
original GymMane.

## Updating from upstream

```powershell
git fetch upstream
git log --oneline coach..upstream/main             # what is new
git merge-tree --write-tree coach upstream/main    # dry run: lists conflicts, changes nothing
git merge upstream/main
flutter analyze
flutter test
```

Conflicts, if any, are limited to the `COACH` hook lines. After a merge, check
that German names and tips still exist for every plan exercise
(`test/coach_food_test.dart` fails otherwise).
