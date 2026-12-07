// COACH: widgets for the coach features. GymMane screens call into these
// through one-line hooks marked `// COACH`.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../models/live_session.dart';
import '../models/workout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/exercise_preview.dart';
import '../widgets/glass.dart';
import '../widgets/ruler_picker.dart';
import '../widgets/ui_kit.dart';
import 'coach_body.dart';
import 'coach_food.dart';
import 'coach_plan.dart';
import 'coach_rules.dart';
import 'coach_sheets.dart';
import 'coach_texts.dart';
import 'exercise_tips_de.dart';

const String kCoachForkUrl = 'https://github.com/volaindnb-del/GymMane';
const String kGymManeUrl = 'https://github.com/InlitX/GymMane';

// --- Shared bits ---------------------------------------------------------------

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(color: context.gc.bgRaised, borderRadius: BorderRadius.circular(20)),
        child: child,
      );
}

Widget _label(GymColors gc, String text) => Text(text,
    style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4));

String _slotTarget(CoachSlot s) => switch (s.mode) {
      SlotMode.weight => '${s.sets} × ${s.low}–${s.high}',
      SlotMode.time => '${s.sets} × ${s.seconds} s',
      SlotMode.cardio => '${s.seconds ~/ 60} min',
    };

// --- Today screen -----------------------------------------------------------------

/// "Training beenden" asks first while working sets are still open: in the gym
/// the link sits next to "Übung entfernen" and a stray tap would end the
/// workout. With everything done it ends straight away, as in GymMane.
Future<void> coachFinishSession(BuildContext context) async {
  final s = fit.session;
  if (s == null) return;
  final open = s.exercises.expand((e) => e.sets).where((st) => st.counts && !st.done).length;
  if (fit.coachActive && open > 0) {
    final ok = await askConfirm(
      context,
      title: CoachText.finishTitle,
      body: CoachText.finishBody(open),
      confirmLabel: CoachText.finishConfirm,
      cancelLabel: t.keepTraining,
    );
    if (!ok || fit.session != s) return;
  }
  fit.finishSession();
}

/// The coach sentence of the day, above the "start" card.
class CoachSituationCard extends StatelessWidget {
  const CoachSituationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final situation = fit.coachSituation;
    final next = fit.coachNextRoutine;
    final (icon, color) = switch (situation) {
      Situation.firstTime => (PhosphorIconsFill.flag, gc.accent),
      Situation.doneToday => (PhosphorIconsFill.checkCircle, gc.sage),
      Situation.tooSoon => (PhosphorIconsFill.personSimpleWalk, gc.sage),
      Situation.comeback => (PhosphorIconsFill.handWaving, gc.accent),
      Situation.deloadWeek => (PhosphorIconsFill.feather, gc.brass),
      Situation.calibration => (PhosphorIconsFill.scales, gc.info),
      Situation.ready => (PhosphorIconsFill.barbell, gc.ember),
    };
    return _Card(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Text(CoachText.situation(situation, next: next?.name ?? 'Training A', week: fit.coachWeekNow),
              style: AppTheme.f(14, weight: FontWeight.w600, color: gc.text, height: 1.4)),
        ),
      ]),
    );
  }
}

/// Below the "start" card: coach hints, weigh-in, food, exercise preview,
/// weight trend, weekly report and links.
class CoachTodayPanel extends StatelessWidget {
  const CoachTodayPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final next = fit.coachNextRoutine;
    final workout = next == null ? null : fit.coachPlan.workouts.where((w) => w.id == next.id).firstOrNull;
    final done = fit.coachSituation == Situation.doneToday;
    final cards = <Widget>[
      if (fit.coachPlanHintDue) _planHint(context, gc),
      if (fit.coachKcalSuggestion case final s?) _kcal(gc, s),
      if (!fit.weighedToday) _weighIn(context, gc),
      if (fit.nutritionBeta) _food(context, gc),
      if (workout != null) _preview(context, gc, workout, done),
      if (fit.coachDailyWeights.length >= 2) _weight(context, gc),
      _report(gc),
      _links(context, gc),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (i, c) in cards.indexed) ...[if (i > 0) const SizedBox(height: 14), c],
    ]);
  }

  Widget _planHint(BuildContext context, GymColors gc) => _Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(PhosphorIconsFill.arrowsClockwise, size: 18, color: gc.ember),
            const SizedBox(width: 12),
            Expanded(
              child: Text(CoachText.planHint(fit.coachPlan.name, fit.coachPlanWeek - 1),
                  style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.text, height: 1.4)),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: PrimaryButton(label: CoachText.planHintShow, height: 46, onTap: () => showCoachPlans(context))),
            const SizedBox(width: 8),
            GhostButton(label: CoachText.planHintLater, icon: PhosphorIconsRegular.clock, onTap: fit.dismissPlanHint),
          ]),
        ]),
      );

  Widget _kcal(GymColors gc, KcalSuggestion s) => _Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(PhosphorIconsFill.lightbulb, size: 18, color: gc.brass),
            const SizedBox(width: 10),
            Text(CoachText.kcalTitle, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
          ]),
          const SizedBox(height: 8),
          Text(
              s.move == KcalMove.lower
                  ? CoachText.kcalLower(s.rate, s.from, s.to)
                  : CoachText.kcalRaise(s.rate, s.from, s.to),
              style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary, height: 1.45)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: PrimaryButton(
                  label: CoachText.kcalAccept, height: 46, onTap: () => fit.answerKcalSuggestion(accept: true)),
            ),
            const SizedBox(width: 8),
            GhostButton(label: CoachText.kcalDismiss, icon: PhosphorIconsRegular.x, onTap: () => fit.answerKcalSuggestion(accept: false)),
          ]),
        ]),
      );

  Widget _weight(BuildContext context, GymColors gc) {
    final avg = fit.coachAverage7;
    final rate = fit.coachWeeklyRate;
    final now = DateTime.now();
    return Pressable(
      onTap: () => showCoachWeight(context),
      child: _Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: _label(gc, CoachText.weight)),
            Icon(PhosphorIconsRegular.caretRight, size: 14, color: gc.textTertiary),
          ]),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(avg == null ? '–' : CoachText.kg(avg),
                  style: AppTheme.f(22, weight: FontWeight.w800, color: gc.text, height: 1.1)),
              Text(CoachText.average7, style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary)),
            ]),
            const SizedBox(width: 16),
            Expanded(
              child: SizedBox(
                height: 44,
                child: CoachWeightChart(
                  daily: fit.coachDailyWeights,
                  from: dayOf(now).subtract(const Duration(days: 28)),
                  to: dayOf(now),
                  compact: true,
                ),
              ),
            ),
          ]),
          if (rate != null) ...[
            const SizedBox(height: 8),
            Text('${CoachText.signedKg(rate)} ${CoachText.perWeek} · ${rateLabel(rate)}',
                style: AppTheme.f(12.5, weight: FontWeight.w700, color: rateColor(gc, rate))),
          ],
        ]),
      ),
    );
  }

  Widget _report(GymColors gc) {
    final r = fit.coachReportNow;
    final thisWeek = r.start == fit.weekStartOf(DateTime.now());
    final bits = [
      CoachText.workouts(r.workouts, r.goal),
      if (r.weight case final w?) CoachText.signedKg(w),
    ];
    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _label(gc, thisWeek ? CoachText.weekThis : CoachText.weekLast),
        const SizedBox(height: 8),
        Text(bits.join(' · '), style: AppTheme.f(15, weight: FontWeight.w800, color: gc.text)),
        const SizedBox(height: 8),
        if (r.gains.isEmpty)
          Text(CoachText.noGains, style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4))
        else
          for (final g in r.gains.take(4))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                Icon(PhosphorIconsBold.arrowUp, size: 13, color: gc.ember),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(g.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(13, weight: FontWeight.w700, color: gc.text)),
                ),
                Text('+${fit.weightLabel(g.to - g.from)}',
                    style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.ember)),
              ]),
            ),
      ]),
    );
  }

  Widget _links(BuildContext context, GymColors gc) {
    Widget link(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: Pressable(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                Icon(icon, size: 18, color: gc.textSecondary),
                const SizedBox(height: 4),
                Text(label, style: AppTheme.f(11.5, weight: FontWeight.w700, color: gc.textSecondary)),
              ]),
            ),
          ),
        );
    return Row(children: [
      link(PhosphorIconsRegular.cookingPot, CoachText.recipes, () => showCoachRecipes(context)),
      const SizedBox(width: 8),
      link(PhosphorIconsRegular.question, CoachText.howTo, () => showCoachHowTo(context)),
      const SizedBox(width: 8),
      link(PhosphorIconsRegular.slidersHorizontal, CoachText.settingsTitle, () => showCoachSettings(context)),
    ]);
  }

  Widget _preview(BuildContext context, GymColors gc, CoachWorkout w, bool done) {
    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Title left, size right; the size drops to its own line when both do not fit
        // ("NÄCHSTES TRAINING: TRAINING B" is long).
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            _label(gc, done ? '${CoachText.nextWorkout}: ${w.name.toUpperCase()}' : w.name.toUpperCase()),
            Text('${w.slots.length} Übungen · ${CoachText.duration(w.minutes)}',
                style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary)),
          ],
        ),
        const SizedBox(height: 10),
        if (!done) ...[
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(PhosphorIconsRegular.fire, size: 15, color: gc.ember),
            const SizedBox(width: 8),
            Expanded(
              child: Text(CoachText.warmup,
                  style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
            ),
          ]),
          const SizedBox(height: 10),
        ],
        for (final (i, s) in w.slots.indexed) _slotRow(context, gc, i, s),
      ]),
    );
  }

  Widget _slotRow(BuildContext context, GymColors gc, int i, CoachSlot s) {
    final ex = fit.exerciseById(s.exercise);
    final name = ex == null ? s.exercise : t.catalogName(ex.id, ex.name);
    final number = s.mode == SlotMode.cardio ? '•' : '${i + 1}';
    final goal = ex == null || s.mode != SlotMode.weight ? null : fit.coachLastAndGoal(ex.id).goal;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: ex == null ? null : () => showExercisePreview(context, ex),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          SizedBox(
            width: 22,
            child: Text(number, style: AppTheme.f(12, weight: FontWeight.w700, color: gc.textTertiary)),
          ),
          Expanded(
            child: Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.text)),
          ),
          const SizedBox(width: 8),
          Text(goal ?? _slotTarget(s), style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary)),
        ]),
      ),
    );
  }

  Widget _weighIn(BuildContext context, GymColors gc) {
    return Pressable(
      onTap: () => askCoachBodyweight(context),
      child: _Card(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(PhosphorIconsRegular.scales, size: 20, color: gc.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(CoachText.weighIn, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
              const SizedBox(height: 2),
              Text(CoachText.weighInHint, style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary)),
            ]),
          ),
          Icon(PhosphorIconsRegular.plus, size: 18, color: gc.textTertiary),
        ]),
      ),
    );
  }

  Widget _food(BuildContext context, GymColors gc) {
    final f = fit.coachFoodToday;
    final favs = fit.coachFavorites;
    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Pressable(
          onTap: fit.goNutrition,
          child: Column(children: [
            _bar(gc, CoachText.kcal, f.kcal, f.kcalGoal, 'kcal', gc.ember),
            const SizedBox(height: 12),
            _bar(gc, CoachText.protein, f.protein, f.proteinGoal, 'g', gc.accent),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _label(gc, CoachText.favorites)),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => showCoachRecipes(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text('${CoachText.allRecipes} ›',
                  style: AppTheme.f(12, weight: FontWeight.w700, color: gc.accent)),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        if (favs.isEmpty)
          Text(CoachText.favoritesEmpty,
              style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4))
        else
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final r in favs) _favChip(context, gc, r),
          ]),
      ]),
    );
  }

  Widget _favChip(BuildContext context, GymColors gc, CoachRecipe r) {
    final protein = fit.coachRecipeMacros(r).protein.round();
    return Semantics(
      button: true,
      label: '${r.name} eintragen',
      child: Pressable(
        scale: 0.96,
        onTap: () => logRecipeWithUndo(context, r),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(100)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(PhosphorIconsBold.plus, size: 12, color: gc.sage),
            const SizedBox(width: 6),
            Flexible(
              child: Text(protein > 0 ? '${r.name} · $protein g' : r.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.text)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _bar(GymColors gc, String label, double value, int goal, String unit, Color color) {
    final frac = goal <= 0 ? 0.0 : (value / goal).clamp(0.0, 1.0);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(label, style: AppTheme.f(13, weight: FontWeight.w600, color: gc.text))),
        Text('${value.round()} / $goal $unit',
            style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(100),
        child: SizedBox(
          height: 8,
          child: Stack(children: [
            Positioned.fill(child: ColoredBox(color: gc.bgRaised2)),
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: frac,
                child: ColoredBox(color: color),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }
}

/// Profile screen: plan and week, opens the coach settings.
class CoachProfileCard extends StatelessWidget {
  const CoachProfileCard({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final active = fit.coachActive;
    return Pressable(
      onTap: () => showCoachSettings(context),
      child: _Card(
        child: Row(children: [
          Icon(PhosphorIconsFill.compass, size: 22, color: active ? gc.ember : gc.textTertiary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(CoachText.settingsTitle, style: AppTheme.f(15, weight: FontWeight.w800, color: gc.text)),
              const SizedBox(height: 2),
              Text(
                  active
                      ? '${fit.coachPlan.name} · ${CoachText.planWeek(fit.coachPlanWeek)}'
                      : '${CoachText.coachMode}: aus',
                  style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.textSecondary)),
            ]),
          ),
          Icon(PhosphorIconsRegular.caretRight, size: 16, color: gc.textTertiary),
        ]),
      ),
    );
  }
}

Future<void> askCoachBodyweight(BuildContext context) async {
  final last = fit.latestBodyweight?.kg ?? (fit.profile.weightKg > 0 ? fit.profile.weightKg : 98);
  final v = await askRuler(
    context,
    title: CoachText.weighIn,
    value: last,
    min: 40,
    max: 200,
    step: 0.1,
    unit: 'kg',
    majorEvery: 10,
    format: (v) => fmt((v * 10).round() / 10),
    hint: CoachText.weighInHint,
    typedDecimals: true,
  );
  if (v == null || v.isNaN || v <= 0) return;
  fit.addBodyweight((v * 10).round() / 10);
}

// --- Session ------------------------------------------------------------------------

/// "Gerät besetzt? → Goblet Squat": one tap to the alternative when the
/// machine is taken, and back again.
Widget? _busyButton(BuildContext context, SessionExercise ex) {
  final s = fit.session;
  if (s == null || s.manual || fit.sessionPaused) return null;
  final i = s.exercises.indexOf(ex);
  final alt = i < 0 ? null : fit.coachBusyAlternative(i);
  if (alt == null) return null;
  final back = ex.swappedFrom == alt.id;
  final gc = context.gc;
  final name = t.catalogName(alt.id, alt.name);
  return Semantics(
    button: true,
    label: back ? CoachText.backToMain : '${CoachText.busy}: $name',
    child: Pressable(
      scale: 0.96,
      onTap: () {
        HapticFeedback.selectionClick();
        fit.swapSessionExercise(i, alt.id);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: gc.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(back ? PhosphorIconsRegular.arrowUUpLeft : PhosphorIconsRegular.prohibit,
              size: 13, color: gc.textSecondary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(back ? '${CoachText.backToMain}: $name' : '${CoachText.busy}? → $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.textSecondary)),
          ),
        ]),
      ),
    ),
  );
}

/// Coach session routines show their own "last time / goal" line instead of
/// GymMane's.
bool get coachOwnsLastRow => fit.coachActive && fit.isCoachRoutine(fit.session?.routineId);

/// Under the exercise name: comeback note, start weight, last time vs goal and
/// the effort rule of the week.
class CoachExerciseHints extends StatelessWidget {
  const CoachExerciseHints({super.key, required this.ex});
  final SessionExercise ex;

  @override
  Widget build(BuildContext context) {
    final s = fit.session;
    if (s == null || !coachOwnsLastRow) return const SizedBox.shrink();
    final gc = context.gc;
    final i = s.exercises.indexOf(ex);
    final weightMode = fit.modeOf(ex.id).isEmpty;
    final nth = fit.nthInSession(ex);
    final lines = fit.coachLastAndGoal(ex.id, nth);
    final children = <Widget>[
      if (i == 0 && fit.coachComebackSession) _banner(gc, PhosphorIconsFill.handWaving, CoachText.comebackBanner, gc.accent),
      ?_busyButton(context, ex),
      if (fit.coachNeedsStartWeight(ex)) _startWeight(context, gc, i),
      if (lines.last != null || lines.goal != null)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => fit.exerciseById(ex.id) == null ? null : showExercisePreview(context, fit.exerciseById(ex.id)!),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (lines.last != null) _line(gc, CoachText.lastTime, lines.last!, gc.textSecondary),
            if (lines.goal != null) ...[
              const SizedBox(height: 3),
              _line(gc, CoachText.goalToday, lines.goal!, gc.ember),
            ],
            if (fit.nextWhy(ex.id) case final why? when weightMode) ...[
              const SizedBox(height: 3),
              Text(why, style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary)),
            ],
          ]),
        ),
      if (weightMode && !fit.isRepsOnly(ex.id))
        Text(fit.coachCalibrating ? CoachText.effortWeek1 : CoachText.effortLater,
            style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary, height: 1.35)),
    ];
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (k, c) in children.indexed) ...[if (k > 0) const SizedBox(height: 8), c],
      ]),
    );
  }

  Widget _line(GymColors gc, String label, String value, Color color) => Row(children: [
        SizedBox(
          width: 96,
          child: Text(label, style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textTertiary)),
        ),
        Flexible(child: Text(value, style: AppTheme.f(13, weight: FontWeight.w700, color: color))),
      ]);

  Widget _banner(GymColors gc, IconData icon, String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 8),
          Flexible(child: Text(text, style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.text))),
        ]),
      );

  Widget _startWeight(BuildContext context, GymColors gc, int i) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: gc.bgRaised2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: gc.ember.withValues(alpha: 0.5)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(CoachText.startWeightTitle, style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
          const SizedBox(height: 4),
          Text(CoachText.startWeightHint,
              style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
          const SizedBox(height: 10),
          PrimaryButton(label: CoachText.startWeightButton, height: 42, onTap: () => _askStart(context, i)),
        ]),
      );

  Future<void> _askStart(BuildContext context, int i) async {
    final ex = fit.exerciseById(this.ex.id);
    final dumbbell = ex?.equipment == 'Dumbbell';
    final v = await askRuler(
      context,
      title: CoachText.startWeightTitle,
      value: dumbbell ? 8 : 20,
      min: 0,
      max: 300,
      step: dumbbell ? 1 : fit.weightStep,
      unit: fit.units,
      majorEvery: 10,
      format: (v) => fmt(v),
      hint: CoachText.startWeightHint,
      typedDecimals: true,
    );
    if (v == null || v.isNaN || v <= 0) return;
    fit.coachSetStartWeight(i, fit.fromDisplayWeight(v));
  }
}

/// Quick effort after a set instead of GymMane's RPE/RIR ruler.
Future<void> showCoachEffortSheet(BuildContext context, int exIdx, int setIdx, double? rpe) {
  final current = effortOf(rpe);
  return showAppSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheet) {
      void pick(Effort? e) {
        HapticFeedback.selectionClick();
        fit.coachSetEffort(exIdx, setIdx, e);
        Navigator.of(sheet).pop();
      }

      return AppSheet(children: [
        SheetTitle(CoachText.effortTitle,
            subtitle: fit.coachCalibrating ? CoachText.effortWeek1 : CoachText.effortLater),
        const SizedBox(height: 16),
        OptionGroup([
          for (final e in Effort.values)
            OptionItem(
              CoachText.effortLabel(e),
              detail: CoachText.effortWhy(e),
              icon: switch (e) {
                Effort.easy => PhosphorIconsRegular.smiley,
                Effort.ok => PhosphorIconsRegular.thumbsUp,
                Effort.hard => PhosphorIconsRegular.lightning,
              },
              selected: current == e,
              onTap: () => pick(e),
            ),
        ]),
        if (rpe != null) ...[
          const SizedBox(height: 12),
          Center(
            child: GhostButton(label: CoachText.effortClear, icon: PhosphorIconsRegular.eraser, onTap: () => pick(null)),
          ),
        ],
      ]);
    },
  );
}

// --- Workout summary ------------------------------------------------------------------

/// "Next time" card after a workout: what goes up and what stays.
List<Widget> coachSummaryCards(BuildContext context, LoggedSession? session) {
  if (session == null || !fit.coachActive || !fit.isCoachRoutine(session.routineId)) return const [];
  final gc = context.gc;
  final lines = fit.coachNextTime(session);
  return [
    const SizedBox(height: 10),
    // Outlined like GymMane's summary cards around it.
    SoftCard(
      radius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _label(gc, CoachText.nextTimeTitle),
        const SizedBox(height: 10),
        if (lines.isEmpty)
          Text(CoachText.nextTimeNone, style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary))
        else
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(l.up ? PhosphorIconsBold.arrowUp : PhosphorIconsRegular.arrowRight,
                      size: 14, color: l.up ? gc.ember : gc.textTertiary),
                ),
                const SizedBox(width: 8),
                // Name left, target right; the target moves under the name when both
                // do not fit ("Rumänisches Kreuzheben" + "mehr Wdh.: 3 × 11 mit 16 kg").
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 2,
                    children: [
                      Text(l.name, style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.text)),
                      Text(l.text,
                          style: AppTheme.f(12.5, weight: FontWeight.w600, color: l.up ? gc.ember : gc.textSecondary)),
                    ],
                  ),
                ),
              ]),
            ),
        const SizedBox(height: 8),
        Text('Als Nächstes: ${fit.coachNextRoutine?.name ?? ''}',
            style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textTertiary)),
      ]),
    ),
  ];
}

// --- Exercise detail -------------------------------------------------------------------

/// Technique tips and common mistakes, under the instructions. [framed]: in a
/// card (detail screen); unframed in the preview, whose surface is already the
/// card colour.
List<Widget> coachTipsSection(BuildContext context, Exercise ex, {bool framed = true}) {
  final tips = kCoachTipsDe[ex.id];
  if (tips == null) return const [];
  final gc = context.gc;
  Widget bullet(String text, IconData icon, Color color) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: 15, color: color)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: AppTheme.f(13.5, weight: FontWeight.w500, color: gc.text, height: 1.45)),
          ),
        ]),
      );
  final body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    _label(gc, CoachText.tipsTitle),
    const SizedBox(height: 6),
    for (final tip in tips.tips) bullet(tip, PhosphorIconsFill.checkCircle, gc.sage),
    const SizedBox(height: 12),
    _label(gc, CoachText.mistakesTitle),
    const SizedBox(height: 6),
    for (final m in tips.mistakes) bullet(m, PhosphorIconsFill.warningCircle, gc.warn),
  ]);
  return framed ? [_Card(child: body), const SizedBox(height: 24)] : [body];
}

/// The same tips in the quick preview, which is what a tap on the exercise
/// picture opens during a workout.
List<Widget> coachPreviewTips(BuildContext context, Exercise ex) {
  final section = coachTipsSection(context, ex, framed: false);
  return section.isEmpty ? const [] : [const SizedBox(height: 24), ...section];
}

// --- About -------------------------------------------------------------------------------

/// Attribution and licences, required by GymMane's additional term (GPL 7b)
/// and by CC BY-SA 4.0 for the exercise art.
class CoachLegalCard extends StatelessWidget {
  const CoachLegalCard({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    Widget link(IconData icon, String label, String value, String url) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).catchError((_) => false),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Icon(icon, size: 18, color: gc.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label.toUpperCase(),
                      style: AppTheme.f(10, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.3)),
                  const SizedBox(height: 3),
                  Text(value, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
                ]),
              ),
              Icon(PhosphorIconsRegular.arrowUpRight, size: 15, color: gc.textTertiary),
            ]),
          ),
        );
    Widget para(String text) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(text, style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.45)),
        );
    return _Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(CoachText.basedOn, style: AppTheme.f(16, weight: FontWeight.w800, color: gc.text)),
        const SizedBox(height: 2),
        Text(CoachText.basedOnDe, style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary)),
        const SizedBox(height: 8),
        link(PhosphorIconsRegular.githubLogo, CoachText.sourceUpstream, 'InlitX/GymMane', kGymManeUrl),
        link(PhosphorIconsRegular.gitFork, CoachText.sourceFork, 'volaindnb-del/GymMane', kCoachForkUrl),
        const SizedBox(height: 8),
        _label(gc, CoachText.licenseTitle),
        para(CoachText.licenseCode),
        para(CoachText.licenseArt),
        para(CoachText.licenseFonts),
      ]),
    );
  }
}
