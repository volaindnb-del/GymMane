// COACH: sheets for phase 2 and 3: recipes, weight trend, coach settings,
// plan switch and "So funktioniert's". All open on top of the current screen,
// so GymMane's navigation needs no new routes.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/nutrition.dart';
import '../services/food_library.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/ui_kit.dart';
import 'coach_body.dart';
import 'coach_demo.dart';
import 'coach_food.dart';
import 'coach_plan.dart';
import 'coach_texts.dart';

Widget _label(GymColors gc, String text) => Text(text,
    style: AppTheme.f(10.5, weight: FontWeight.w700, color: gc.textTertiary, letterSpacing: 1.4));

Future<void> _sheet(BuildContext context, WidgetBuilder builder) => showAppSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: builder,
    );

// --- Recipes ---------------------------------------------------------------------------

String recipeCatName(RecipeCat c) => switch (c) {
      RecipeCat.breakfast => CoachText.recipeCatBreakfast,
      RecipeCat.main => CoachText.recipeCatMain,
      RecipeCat.snack => CoachText.recipeCatSnack,
    };

String recipeLine(CoachRecipe r) {
  final m = fit.coachRecipeMacros(r);
  return '${m.kcal.round()} kcal · ${m.protein.round()} g Protein · ${CoachText.minutes(r.minutes)}';
}

/// Logs one portion and shows a toast with undo.
Future<void> logRecipeWithUndo(BuildContext context, CoachRecipe r) async {
  HapticFeedback.selectionClick();
  await FoodLibrary.load();
  final added = fit.logCoachRecipe(r);
  if (added.isEmpty || !context.mounted) return;
  showNotchToast(context, CoachText.logged(r.name),
      icon: PhosphorIconsFill.forkKnife,
      accent: context.gc.sage,
      action: CoachText.undo,
      onTap: () => fit.undoCoachLog(added));
}

Future<void> showCoachRecipes(BuildContext context, {RecipeCat? cat}) async {
  await FoodLibrary.load();
  if (!context.mounted) return;
  return _sheet(context, (_) => _RecipesSheet(initial: cat ?? _catForNow()));
}

RecipeCat _catForNow() {
  final h = DateTime.now().hour;
  return h < 11 ? RecipeCat.breakfast : (h >= 15 && h < 18 ? RecipeCat.snack : RecipeCat.main);
}

class _RecipesSheet extends StatefulWidget {
  const _RecipesSheet({required this.initial});
  final RecipeCat initial;

  @override
  State<_RecipesSheet> createState() => _RecipesSheetState();
}

class _RecipesSheetState extends State<_RecipesSheet> {
  late RecipeCat _cat = widget.initial;

  @override
  Widget build(BuildContext context) {
    final list = [for (final r in kCoachRecipes) if (r.cat == _cat) r];
    return ListenableBuilder(
      listenable: fit,
      builder: (context, _) => AppSheet(maxHeight: 0.92, children: [
        const SheetTitle(CoachText.recipes, subtitle: CoachText.recipesHint),
        const SizedBox(height: 16),
        Center(
          child: SegToggle([
            for (final c in RecipeCat.values) SegOption(recipeCatName(c), c == _cat, () => setState(() => _cat = c)),
          ]),
        ),
        const SizedBox(height: 14),
        for (final r in list) ...[
          _RecipeRow(recipe: r),
          const SizedBox(height: 8),
        ],
      ]),
    );
  }
}

class _RecipeRow extends StatelessWidget {
  const _RecipeRow({required this.recipe});
  final CoachRecipe recipe;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final fav = fit.isCoachFavorite(recipe);
    return Pressable(
      onTap: () => showCoachRecipe(context, recipe),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        decoration: BoxDecoration(color: gc.bgRaised2, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(recipe.name, style: AppTheme.f(14.5, weight: FontWeight.w700, color: gc.text)),
              const SizedBox(height: 3),
              Text(recipeLine(recipe), style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary)),
            ]),
          ),
          Semantics(
            button: true,
            label: 'Favorit',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                fit.toggleCoachFavorite(recipe);
              },
              child: Padding(padding: const EdgeInsets.all(10), child: FavoriteStar(on: fav)),
            ),
          ),
        ]),
      ),
    );
  }
}

Future<void> showCoachRecipe(BuildContext context, CoachRecipe r) async {
  await FoodLibrary.load();
  if (!context.mounted) return;
  return _sheet(context, (sheet) => ListenableBuilder(
        listenable: fit,
        builder: (context, _) {
          final gc = context.gc;
          final items = fit.coachRecipeItems(r);
          final m = fit.coachRecipeMacros(r);
          Widget stat(String value, String label) => Expanded(
                child: Column(children: [
                  Text(value, style: AppTheme.f(17, weight: FontWeight.w800, color: gc.text)),
                  const SizedBox(height: 2),
                  Text(label, style: AppTheme.f(11, weight: FontWeight.w600, color: gc.textTertiary)),
                ]),
              );
          return AppSheet(maxHeight: 0.92, children: [
            SheetTitle(r.name, subtitle: '${recipeCatName(r.cat)} · ${CoachText.minutes(r.minutes)}'),
            const SizedBox(height: 16),
            Row(children: [
              stat('${m.kcal.round()}', 'kcal'),
              stat('${m.protein.round()} g', 'Protein'),
              stat('${m.carbs.round()} g', 'Kohlenh.'),
              stat('${m.fat.round()} g', 'Fett'),
            ]),
            const SizedBox(height: 18),
            _label(gc, CoachText.ingredients),
            const SizedBox(height: 8),
            for (final e in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(child: Text(e.name, style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.text))),
                  Text('${e.totalGrams.round()} ${e.liquid ? 'ml' : 'g'}',
                      style: AppTheme.f(13, weight: FontWeight.w600, color: gc.textSecondary)),
                ]),
              ),
            const SizedBox(height: 16),
            _label(gc, CoachText.steps),
            const SizedBox(height: 8),
            for (final (i, step) in r.steps.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: 22,
                    child: Text('${i + 1}.', style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.ember)),
                  ),
                  Expanded(
                    child: Text(step, style: AppTheme.f(13.5, weight: FontWeight.w500, color: gc.text, height: 1.45)),
                  ),
                ]),
              ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: CoachText.logRecipe,
              onTap: () {
                Navigator.of(sheet).pop();
                logRecipeWithUndo(context, r);
              },
            ),
            const SizedBox(height: 8),
            Center(
              child: GhostButton(
                label: fit.isCoachFavorite(r) ? 'Aus Favoriten entfernen' : 'Zu Favoriten',
                icon: fit.isCoachFavorite(r) ? PhosphorIconsFill.star : PhosphorIconsRegular.star,
                onTap: () => fit.toggleCoachFavorite(r),
              ),
            ),
          ]);
        },
      ));
}

// --- Weight trend ------------------------------------------------------------------------

Future<void> showCoachWeight(BuildContext context) => _sheet(context, (_) => const _WeightSheet());

class _WeightSheet extends StatefulWidget {
  const _WeightSheet();

  @override
  State<_WeightSheet> createState() => _WeightSheetState();
}

class _WeightSheetState extends State<_WeightSheet> {
  int _weeks = 8;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: fit,
      builder: (context, _) {
        final gc = context.gc;
        final daily = fit.coachDailyWeights;
        final now = DateTime.now();
        final from = _weeks == 0 || daily.isEmpty
            ? (daily.isEmpty ? dayOf(now) : daily.first.day)
            : dayOf(now).subtract(Duration(days: _weeks * 7));
        final avg = fit.coachAverage7;
        final rate = fit.coachWeeklyRate;
        return AppSheet(maxHeight: 0.92, children: [
          const SheetTitle(CoachText.weightTitle, subtitle: CoachText.corridor),
          const SizedBox(height: 16),
          Row(children: [
            _bigStat(gc, avg == null ? '–' : CoachText.kg(avg), CoachText.average7),
            _bigStat(gc, rate == null ? '–' : CoachText.signedKg(rate), CoachText.perWeek,
                color: rate == null ? null : rateColor(gc, rate)),
            _bigStat(gc, '${daily.length}', CoachText.weighIns),
          ]),
          if (rate != null) ...[
            const SizedBox(height: 10),
            Center(
              child: Text(rateLabel(rate),
                  style: AppTheme.f(12.5, weight: FontWeight.w700, color: rateColor(gc, rate))),
            ),
          ],
          const SizedBox(height: 16),
          Center(
            child: SegToggle([
              SegOption('4 Wo.', _weeks == 4, () => setState(() => _weeks = 4)),
              SegOption('8 Wo.', _weeks == 8, () => setState(() => _weeks = 8)),
              SegOption('12 Wo.', _weeks == 12, () => setState(() => _weeks = 12)),
              SegOption('Alles', _weeks == 0, () => setState(() => _weeks = 0)),
            ]),
          ),
          const SizedBox(height: 14),
          if (daily.length < 2)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Text(CoachText.notEnough,
                  textAlign: TextAlign.center,
                  style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
            )
          else
            SizedBox(height: 240, child: CoachWeightChart(daily: daily, from: from, to: dayOf(now))),
          const SizedBox(height: 12),
          _legend(gc),
          const SizedBox(height: 14),
          Text(CoachText.weightRule,
              textAlign: TextAlign.center,
              style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
        ]);
      },
    );
  }

  Widget _bigStat(GymColors gc, String value, String label, {Color? color}) => Expanded(
        child: Column(children: [
          Text(value, style: AppTheme.f(18, weight: FontWeight.w800, color: color ?? gc.text)),
          const SizedBox(height: 2),
          Text(label, style: AppTheme.f(11, weight: FontWeight.w600, color: gc.textTertiary)),
        ]),
      );

  Widget _legend(GymColors gc) {
    Widget item(Widget mark, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
          mark,
          const SizedBox(width: 6),
          Text(text, style: AppTheme.f(11.5, weight: FontWeight.w600, color: gc.textSecondary)),
        ]);
    return Wrap(alignment: WrapAlignment.center, spacing: 16, runSpacing: 6, children: [
      item(Container(width: 7, height: 7, decoration: BoxDecoration(color: gc.textTertiary, shape: BoxShape.circle)),
          'Tageswert'),
      item(Container(width: 16, height: 3, color: gc.ember), CoachText.average7),
      item(Container(width: 16, height: 9, color: gc.sage.withValues(alpha: 0.25)), 'Zielbereich'),
    ]);
  }
}

String rateLabel(double rate) {
  if (onTrack(rate)) return CoachText.onTrack;
  return -rate < kLossMin ? CoachText.tooSlow : CoachText.tooFast;
}

Color rateColor(GymColors gc, double rate) {
  if (onTrack(rate)) return gc.sage;
  return -rate < kLossMin ? gc.warn : gc.danger;
}

/// Daily weigh-ins as dots, the 7-day average as a line and the target
/// corridor (0.5-0.9 kg less per week) starting at the first average shown.
class CoachWeightChart extends StatelessWidget {
  const CoachWeightChart({super.key, required this.daily, required this.from, required this.to, this.compact = false});
  final List<DayWeight> daily;
  final DateTime from;
  final DateTime to;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final line = [for (final p in averageLine(daily, to)) if (!p.day.isBefore(from)) p];
    final dots = [for (final p in daily) if (!p.day.isBefore(from) && !p.day.isAfter(to)) p];
    return CustomPaint(
      painter: _WeightPainter(
        dots: dots,
        line: line,
        from: from,
        to: to,
        compact: compact,
        dotColor: gc.textTertiary,
        lineColor: gc.ember,
        bandColor: gc.sage,
        gridColor: gc.border,
        labelStyle: AppTheme.f(10, weight: FontWeight.w600, color: gc.textTertiary),
      ),
      size: Size.infinite,
    );
  }
}

class _WeightPainter extends CustomPainter {
  _WeightPainter({
    required this.dots,
    required this.line,
    required this.from,
    required this.to,
    required this.compact,
    required this.dotColor,
    required this.lineColor,
    required this.bandColor,
    required this.gridColor,
    required this.labelStyle,
  });

  final List<DayWeight> dots;
  final List<DayWeight> line;
  final DateTime from;
  final DateTime to;
  final bool compact;
  final Color dotColor;
  final Color lineColor;
  final Color bandColor;
  final Color gridColor;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (dots.isEmpty && line.isEmpty) return;
    final days = math.max(1, to.difference(from).inDays);
    final start = line.isEmpty ? null : line.first;
    final weeks = start == null ? 0.0 : to.difference(start.day).inDays / 7;
    final bandHi = start == null ? null : start.kg - kLossMin * weeks;
    final bandLo = start == null ? null : start.kg - kLossMax * weeks;

    final values = [for (final p in dots) p.kg, for (final p in line) p.kg, ?bandLo, ?start?.kg];
    var lo = values.reduce(math.min);
    var hi = values.reduce(math.max);
    if (hi - lo < 2) {
      final mid = (hi + lo) / 2;
      lo = mid - 1;
      hi = mid + 1;
    }
    lo = (lo - 0.3).floorToDouble();
    hi = (hi + 0.3).ceilToDouble();

    final left = compact ? 0.0 : 34.0;
    final bottom = compact ? 0.0 : 18.0;
    final w = size.width - left;
    final h = size.height - bottom;
    double x(DateTime d) => left + w * (d.difference(from).inHours / 24 / days).clamp(0.0, 1.0);
    double y(double kg) => h * (1 - (kg - lo) / (hi - lo));

    if (!compact) {
      final grid = Paint()
        ..color = gridColor
        ..strokeWidth = 1;
      final step = hi - lo > 8 ? 2.0 : 1.0;
      for (var v = lo; v <= hi + 0.001; v += step) {
        canvas.drawLine(Offset(left, y(v)), Offset(size.width, y(v)), grid);
        final tp = TextPainter(
          text: TextSpan(text: v.toStringAsFixed(0), style: labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(0, y(v) - tp.height / 2));
      }
      for (final d in [from, to]) {
        final tp = TextPainter(
          text: TextSpan(text: '${d.day}.${d.month}.', style: labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final dx = d == from ? left : size.width - tp.width;
        tp.paint(canvas, Offset(dx, h + 4));
      }
    }

    if (start != null && bandHi != null && bandLo != null) {
      final band = Path()
        ..moveTo(x(start.day), y(start.kg))
        ..lineTo(x(to), y(bandHi))
        ..lineTo(x(to), y(bandLo))
        ..close();
      canvas.drawPath(band, Paint()..color = bandColor.withValues(alpha: 0.22));
    }

    final dot = Paint()..color = dotColor.withValues(alpha: 0.8);
    for (final p in dots) {
      canvas.drawCircle(Offset(x(p.day), y(p.kg)), compact ? 2 : 3, dot);
    }

    if (line.length >= 2) {
      final path = Path()..moveTo(x(line.first.day), y(line.first.kg));
      for (final p in line.skip(1)) {
        path.lineTo(x(p.day), y(p.kg));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = compact ? 2 : 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_WeightPainter old) =>
      old.dots != dots || old.line != line || old.from != from || old.to != to || old.lineColor != lineColor;
}

// --- Coach settings ---------------------------------------------------------------------

Future<void> showCoachSettings(BuildContext context) => _sheet(context, (_) => const _SettingsSheet());

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: fit,
      builder: (context, _) {
        final gc = context.gc;
        OptionItem toggle(String label, String hint, bool on, ValueChanged<bool> set) => OptionItem(
              label,
              detail: hint,
              trailing: TinySwitch(on: on),
              onTap: () {
                HapticFeedback.selectionClick();
                set(!on);
              },
            );
        final plan = fit.coachPlan;
        return AppSheet(maxHeight: 0.92, children: [
          const SheetTitle(CoachText.settingsTitle),
          const SizedBox(height: 16),
          OptionGroup([
            toggle(CoachText.coachMode, fit.coachMode ? CoachText.coachModeHint : CoachText.coachModeOff, fit.coachMode,
                fit.setCoachMode),
          ]),
          if (fit.coachActive) ...[
            const SizedBox(height: 18),
            _label(gc, CoachText.planTitle.toUpperCase()),
            const SizedBox(height: 8),
            OptionGroup([
              OptionItem(
                plan.name,
                icon: PhosphorIconsRegular.barbell,
                detail: '${CoachText.planWeek(fit.coachPlanWeek)} · ${plan.workouts.map((w) => w.name).join(' · ')}',
                trailing: Icon(PhosphorIconsRegular.caretRight, size: 16, color: gc.textTertiary),
                onTap: () => showCoachPlans(context),
              ),
            ]),
            const SizedBox(height: 18),
            _label(gc, CoachText.reminders),
            const SizedBox(height: 8),
            OptionGroup([
              toggle(CoachText.remindWeigh, CoachText.remindWeighHint, fit.remindWeigh,
                  (v) => fit.setCoachReminder('weigh', v)),
              toggle(CoachText.remindWaist, CoachText.remindWaistHint, fit.remindWaist,
                  (v) => fit.setCoachReminder('waist', v)),
              toggle(CoachText.remindPhotos, CoachText.remindPhotosHint, fit.remindPhotos,
                  (v) => fit.setCoachReminder('photos', v)),
              toggle(CoachText.remindTrain, CoachText.remindTrainHint, fit.remindTrain,
                  (v) => fit.setCoachReminder('train', v)),
            ]),
            if (kIsWeb) ...[
              const SizedBox(height: 6),
              Text(CoachText.remindWeb,
                  textAlign: TextAlign.center,
                  style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textTertiary)),
            ],
            const SizedBox(height: 18),
            _label(gc, CoachText.more),
            const SizedBox(height: 8),
            OptionGroup([
              OptionItem(CoachText.recipes,
                  icon: PhosphorIconsRegular.cookingPot, onTap: () => showCoachRecipes(context)),
              OptionItem(CoachText.weightTitle,
                  icon: PhosphorIconsRegular.chartLine, onTap: () => showCoachWeight(context)),
              OptionItem(CoachText.howTo, icon: PhosphorIconsRegular.question, onTap: () => showCoachHowTo(context)),
              if (kDebugMode)
                OptionItem('Testdaten (nur PC/Debug)',
                    icon: PhosphorIconsRegular.flask, onTap: () => showCoachDemo(context)),
            ]),
            const SizedBox(height: 18),
            _label(gc, CoachText.hidden.toUpperCase()),
            const SizedBox(height: 6),
            Text(CoachText.hiddenList,
                style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.45)),
          ],
        ]);
      },
    );
  }
}

// --- Plans ----------------------------------------------------------------------------------

Future<void> showCoachPlans(BuildContext context) => _sheet(context, (sheet) {
      final gc = context.gc;
      return ListenableBuilder(
        listenable: fit,
        builder: (context, _) => AppSheet(maxHeight: 0.92, children: [
          const SheetTitle(CoachText.planSwitch, subtitle: CoachText.planSwitchNote),
          const SizedBox(height: 16),
          for (final p in kCoachPlans) ...[
            _PlanCard(
              plan: p,
              current: p.id == fit.coachPlanId,
              onPick: () async {
                final ok = await _confirmSwitch(context, p);
                if (ok != true || !sheet.mounted) return;
                fit.switchCoachPlan(p.id);
                Navigator.of(sheet).pop();
                if (context.mounted) {
                  showNotchToast(context, CoachText.planSwitched(p.name),
                      icon: PhosphorIconsFill.barbell, accent: gc.ember);
                }
              },
            ),
            const SizedBox(height: 10),
          ],
        ]),
      );
    });

Future<bool?> _confirmSwitch(BuildContext context, CoachPlan p) => showAppSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (s) => AppSheet(children: [
        SheetTitle('${p.name} starten?', subtitle: CoachText.planSwitchNote),
        const SizedBox(height: 18),
        PrimaryButton(label: CoachText.planPick, onTap: () => Navigator.of(s).pop(true)),
        const SizedBox(height: 8),
        Center(child: GhostButton(label: CoachText.planHintLater, icon: PhosphorIconsRegular.clock, onTap: () => Navigator.of(s).pop(false))),
      ]),
    );

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.current, required this.onPick});
  final CoachPlan plan;
  final bool current;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: gc.bgRaised2,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: current ? gc.ember : Colors.transparent, width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(plan.name, style: AppTheme.f(15.5, weight: FontWeight.w800, color: gc.text))),
          Text(
              '${plan.perWeek}× / Woche · '
              '${CoachText.duration(plan.workouts.map((w) => w.minutes).reduce((a, b) => a > b ? a : b))}',
              style: AppTheme.f(12, weight: FontWeight.w700, color: gc.textTertiary)),
        ]),
        const SizedBox(height: 4),
        Text(plan.blurb, style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
        const SizedBox(height: 10),
        for (final w in plan.workouts)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: '${w.name}: ', style: AppTheme.f(12, weight: FontWeight.w700, color: gc.text)),
                TextSpan(
                  text: [
                    [
                      for (final s in w.slots)
                        if (s.mode == SlotMode.weight) _exName(s.exercise),
                    ].join(', '),
                    for (final s in w.slots)
                      if (s.mode == SlotMode.cardio) 'Cardio ${s.seconds ~/ 60} min ${_exName(s.exercise)}',
                  ].join(' · '),
                  style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary),
                ),
              ]),
            ),
          ),
        const SizedBox(height: 6),
        if (current)
          Text(CoachText.planCurrent,
              textAlign: TextAlign.center, style: AppTheme.f(13, weight: FontWeight.w700, color: gc.ember))
        else
          PrimaryButton(label: CoachText.planPick, height: 42, onTap: onPick),
      ]),
    );
  }
}

String _exName(String id) {
  final ex = fit.exerciseById(id);
  return ex == null ? id : t.catalogName(ex.id, ex.name);
}

// --- How it works ------------------------------------------------------------------------

Future<void> showCoachHowTo(BuildContext context) => _sheet(context, (_) {
      final gc = context.gc;
      return AppSheet(maxHeight: 0.92, children: [
        const SheetTitle(CoachText.howTo),
        const SizedBox(height: 18),
        for (final (i, (rule, why)) in CoachText.howToRules(cardio: fit.coachPlan.cardio, cardioStart: fit.coachPlan.cardioStart).indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: gc.ember.withValues(alpha: 0.16), shape: BoxShape.circle),
                child: Text('${i + 1}', style: AppTheme.f(12.5, weight: FontWeight.w800, color: gc.ember)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(rule, style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text, height: 1.35)),
                  const SizedBox(height: 2),
                  Text(why, style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
                ]),
              ),
            ]),
          ),
      ]);
    });

/// Small helper for the Today screen and the summary: food macros as text.
String macroLine(Macros m) => '${m.kcal.round()} kcal · ${m.protein.round()} g Protein';
