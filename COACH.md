# Coach (fork of GymMane)

Personal coaching layer on top of [GymMane](https://github.com/InlitX/GymMane)
by InlitX. Based on GymMane by InlitX. GPL-3.0 with the attribution term in
[ADDITIONAL_TERMS.md](ADDITIONAL_TERMS.md); exercise art CC BY-SA 4.0, see
[CREDITS.md](CREDITS.md).

## What the fork changes

All coach code lives in `lib/coach/`:

| File | Purpose |
|---|---|
| `coach_plan.dart` | Plan A/B as data: slots, rep ranges, rest, load steps, alternatives, John Reed place |
| `coach_rules.dart` | Pure decisions (rule 4 "twice under the range", rule 6 "all easy", weeks, today's situation) |
| `coach_state.dart` | `CoachState` mixin, a `part` of `fit_state.dart`, applied last so it wraps upstream methods |
| `coach_ui.dart` | Today panel, session hints, effort sheet, "next time" card, tips, licence card |
| `coach_texts.dart` | German UI texts |
| `catalog_de.dart` | German names and instructions for every plan exercise |
| `exercise_tips_de.dart` | 3 technique tips and 1–2 common mistakes per plan exercise |

Every edit to an upstream file is a short hook marked `COACH`
(`git grep -n COACH -- lib android`).

## Custom exercises (missing from the GymMane catalogue)

| Exercise | Id | Why |
|---|---|---|
| Latzug-Maschine | `coach-lat-machine` | Catalogue only has cable lat pulldowns |

## Build

```powershell
flutter test
flutter build apk --release --target-platform android-arm64
```

Release signing reads `android/key.properties` (git-ignored). The keystore
lives outside the repo. App id `at.konfx.coach`, so it installs next to the
original GymMane.

## Updating from upstream

```powershell
git fetch upstream
git merge upstream/main
flutter test
```

Conflicts, if any, are limited to the `COACH` hook lines.
