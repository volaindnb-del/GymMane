import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/coach/coach_plan.dart';
import 'package:gymmane/coach/coach_texts.dart';
import 'package:gymmane/coach/coach_ui.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/profile.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
    fit.startCountdown = false;
    fit.setLanguage('de');
    fit.ensureCoachPlan();
  });

  tearDown(() {
    if (fit.session != null) fit.saveAndExit();
  });

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1236, 2745); // about 412 x 915 dp
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<void> visit(WidgetTester tester, String route) async {
    phone(tester);
    fit.route = route;
    await tester.pumpWidget(const GymManeApp());
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull, reason: '$route crashed');
  }

  /// Ends a running workout and unmounts the app so no timers stay pending.
  Future<void> end(WidgetTester tester) async {
    if (fit.session != null) fit.saveAndExit();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  void history() {
    final n = DateTime.now();
    fit.sessions.add(LoggedSession(DateTime(n.year, n.month, n.day - 3, 18), 3600, [
      LoggedExercise('7zdxRTl', 'Leg Press', 'quads', [LoggedSet(10, 100), LoggedSet(10, 100), LoggedSet(10, 100)]),
    ], routineId: 'coach-a'));
  }

  testWidgets('Today screen shows the coach sentence, start button and preview', (tester) async {
    await visit(tester, 'home');
    expect(find.byType(CoachSituationCard), findsOneWidget);
    expect(find.byType(CoachTodayPanel), findsOneWidget);
    expect(find.text('Training A starten'), findsOneWidget);
    expect(find.text(CoachText.weighIn), findsOneWidget);
    expect(find.text('Beinpresse'), findsOneWidget);
  });

  testWidgets('Today screen after a workout', (tester) async {
    history();
    await visit(tester, 'home');
    expect(find.byType(CoachSituationCard), findsOneWidget);
  });

  testWidgets('About shows the GymMane attribution', (tester) async {
    await visit(tester, 'about');
    expect(find.text(CoachText.basedOn), findsOneWidget);
  });

  testWidgets('exercise detail shows German steps and tips', (tester) async {
    fit.activeExerciseId = '7zdxRTl';
    await visit(tester, 'exercise-detail');
    expect(find.text('Beinpresse'), findsWidgets);
    await tester.scrollUntilVisible(find.text(CoachText.tipsTitle), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(CoachText.tipsTitle), findsOneWidget);
  });

  testWidgets('first session asks for a start weight and offers "machine taken"', (tester) async {
    phone(tester);
    fit.route = 'home';
    await tester.pumpWidget(const GymManeApp());
    fit.startRoutine(fit.routines.firstWhere((r) => r.id == 'coach-a'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    expect(find.text(CoachText.startWeightTitle), findsWidgets);
    expect(find.textContaining(CoachText.busy), findsOneWidget);
    await end(tester);
  });

  testWidgets('with history the session shows last time and the goal', (tester) async {
    history();
    phone(tester);
    fit.route = 'home';
    await tester.pumpWidget(const GymManeApp());
    fit.startRoutine(fit.routines.firstWhere((r) => r.id == 'coach-a'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    expect(find.text('3 × 10 mit 100 kg'), findsOneWidget);
    expect(find.text('3 × 11 mit 100 kg'), findsWidgets);
    await end(tester);
  });

  testWidgets('effort sheet opens with three choices', (tester) async {
    phone(tester);
    fit.route = 'home';
    await tester.pumpWidget(const GymManeApp());
    fit.startRoutine(fit.routines.firstWhere((r) => r.id == 'coach-a'));
    await tester.pump(const Duration(milliseconds: 600));
    final context = tester.element(find.byType(CoachExerciseHints).first);
    showCoachEffortSheet(context, 0, 1, null);
    for (var k = 0; k < 6; k++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(tester.takeException(), isNull);
    expect(find.text(CoachText.effortEasy), findsOneWidget);
    expect(find.text(CoachText.effortOk), findsOneWidget);
    expect(find.text(CoachText.effortHard), findsOneWidget);
    await tester.tap(find.text(CoachText.effortEasy));
    await tester.pump(const Duration(milliseconds: 600));
    expect(fit.session!.exercises.first.sets[1].rpe, 6);
    await end(tester);
  });

  testWidgets('summary lists what goes up next time', (tester) async {
    history();
    phone(tester);
    fit.route = 'home';
    await tester.pumpWidget(const GymManeApp());
    fit.startRoutine(fit.routines.firstWhere((r) => r.id == 'coach-a'));
    final legPress = fit.session!.exercises.first;
    for (var j = 0; j < legPress.sets.length; j++) {
      legPress.sets[j].reps = legPress.sets[j].kind == SetKind.warmup ? 10 : 12;
      fit.toggleSet(0, j);
    }
    fit.finishSession();
    await tester.pump(const Duration(milliseconds: 800));
    expect(tester.takeException(), isNull);
    expect(find.text(CoachText.nextTimeTitle), findsOneWidget);
    await end(tester);
  });

  test('German labels keep their capitalised nouns', () {
    expect(titleCase('DIESE WOCHE'), 'Diese Woche');
    expect(titleCase('HEUTIGES TRAINING'), 'Heutiges Training');
    expect(titleCase('DEINE TRAININGSPLÄNE'), 'Deine Trainingspläne');
    expect(sentenceCase('WDH. L'), 'Wdh. L');
  });

  test('the GymMane weekly day goal follows the plan', () {
    fit.coachStartup();
    expect(fit.weeklyTarget, fit.coachPlan.perWeek);
    expect(fit.weeklyTarget, 3);
  });

  test('a fresh start reports this week, not an empty last week', () {
    final r = fit.coachReportNow;
    expect(r.start, fit.weekStartOf(DateTime.now()));
  });

  testWidgets('ending with sets still open asks first', (tester) async {
    phone(tester);
    fit.route = 'home';
    await tester.pumpWidget(const GymManeApp());
    fit.startRoutine(fit.routines.firstWhere((r) => r.id == 'coach-a'));
    await tester.pump(const Duration(milliseconds: 600));
    final context = tester.element(find.byType(CoachExerciseHints).first);

    unawaited(coachFinishSession(context));
    for (var k = 0; k < 6; k++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(find.text(CoachText.finishTitle), findsOneWidget);
    await tester.tap(find.text(t.keepTraining));
    await tester.pump(const Duration(milliseconds: 600));
    expect(fit.session, isNotNull, reason: 'cancel keeps the workout running');

    unawaited(coachFinishSession(context));
    for (var k = 0; k < 6; k++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await tester.tap(find.text(CoachText.finishConfirm));
    await tester.pump(const Duration(milliseconds: 600));
    expect(fit.session?.complete ?? true, isTrue, reason: 'confirm ends it');
    await end(tester);
  });

  testWidgets('all sets done: ends without asking', (tester) async {
    phone(tester);
    fit.route = 'home';
    await tester.pumpWidget(const GymManeApp());
    fit.startRoutine(fit.routines.firstWhere((r) => r.id == 'coach-a'));
    await tester.pump(const Duration(milliseconds: 600));
    for (final e in fit.session!.exercises) {
      for (final st in e.sets) {
        st.done = true;
      }
    }
    final context = tester.element(find.byType(CoachExerciseHints).first);
    unawaited(coachFinishSession(context));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text(CoachText.finishTitle), findsNothing);
    expect(fit.session?.complete ?? true, isTrue);
    await end(tester);
  });

  test('open-sets message', () {
    expect(CoachText.finishBody(2), 'Noch 2 Sätze offen. Erledigte Sätze werden gespeichert.');
    expect(CoachText.finishBody(1), contains('1 Satz offen'));
  });

  test('no stranger identity in coach mode', () {
    expect(fit.profile.name, kDefaultName, reason: 'GymMane default before the coach setup');
    fit.coachStartup();
    expect(fit.profile.name, '');
    expect(fit.profile.badge, '');
    expect(fit.displayName, CoachText.profileNoName);
    expect(fit.hasOwnIdentity, isFalse);
  });

  test('an own name survives the coach setup', () {
    fit.profile.name = 'Max';
    fit.coachStartup();
    expect(fit.profile.name, 'Max');
    expect(fit.displayName, 'Max');
  });

  test('the cardio rule follows the plan', () {
    String rule(CoachPlan p) => CoachText.howToRules(cardio: p.cardio, cardioStart: p.cardioStart)[5].$1;
    expect(rule(kCoachPlanAB), 'Erst Kraft, dann 35–40 min Cardio.');
    expect(rule(kCoachPlanCD), 'Erst Kraft, dann 30 min Cardio.');
    expect(rule(kCoachPlanUL), 'Erst Kraft, dann 25–30 min Cardio.');
    expect(CoachText.howToRules(cardio: kCoachPlanUL.cardio)[5].$2, isNot(contains('2 Wochen')));
  });

  test('focus mode keeps the plan set counts: no per-muscle tuning', () {
    fit.focusKept = null;
    fit.muscleTune = true; // resetAllData leaves settings alone
    fit.coachStartup();
    expect(fit.muscleTune, isFalse);
    fit.setCoachMode(false);
    expect(fit.muscleTune, isTrue, reason: 'restored when coach mode goes off');
  });

  test('installs already in focus mode get the tuning switched off too', () {
    fit.coachStartup();
    fit.focusKept!.remove('tune');
    fit.muscleTune = true;
    fit.coachStartup();
    expect(fit.muscleTune, isFalse);
    expect(fit.focusKept!['tune'], isTrue);
  });
}

