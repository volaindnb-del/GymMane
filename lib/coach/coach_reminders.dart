// COACH: reminders from briefing 4.6 that GymMane does not have: weigh-in
// every morning, waist on Sundays and "time to train" after 3 days without a
// workout. Progress photos reuse GymMane's own 14-day photo reminder.
//
// Everything is scheduled ahead as single notifications (like GymMane's
// TrainReminder), so a day that is already done can simply be skipped.

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../services/notif_sound.dart';
import '../services/train_reminder.dart' show atLocal, reminderMode;

/// Pure planning, unit tested: when each reminder fires.
abstract final class CoachReminderPlan {
  static const int weighHour = 8;
  static const int waistHour = 9;
  static const int trainHour = 17;
  static const int trainAfterDays = 3;

  /// Daily weigh-in at 8:00 for [days] days, skipping today once weighed.
  static List<DateTime> weighIns(DateTime now, {required bool weighedToday, int days = 14}) => [
        for (var i = 0; i < days; i++)
          if (DateTime(now.year, now.month, now.day + i, weighHour) case final at
              when at.isAfter(now) && !(i == 0 && weighedToday))
            at,
      ];

  /// Sundays at 9:00, skipping today once the waist is measured.
  static List<DateTime> waist(DateTime now, {required bool measuredToday, int weeks = 4}) {
    final out = <DateTime>[];
    for (var i = 0; out.length < weeks && i < weeks * 7 + 7; i++) {
      final at = DateTime(now.year, now.month, now.day + i, waistHour);
      if (at.weekday != DateTime.sunday || !at.isAfter(now)) continue;
      if (i == 0 && measuredToday) continue;
      out.add(at);
    }
    return out;
  }

  /// 17:00 on the 3rd day after the last workout, then daily until the next
  /// workout (at most [max] in advance). No workout yet: nothing.
  static List<DateTime> training(DateTime now, DateTime? lastWorkout, {int max = 5}) {
    if (lastWorkout == null) return const [];
    final out = <DateTime>[];
    for (var i = trainAfterDays; out.length < max && i < trainAfterDays + 30; i++) {
      final at = DateTime(lastWorkout.year, lastWorkout.month, lastWorkout.day + i, trainHour);
      if (at.isAfter(now)) out.add(at);
    }
    return out;
  }
}

class CoachReminders {
  CoachReminders._();
  static final CoachReminders instance = CoachReminders._();

  static const _weighId = 1300;
  static const _waistId = 1320;
  static const _trainId = 1330;
  static const _slots = {_weighId: 14, _waistId: 8, _trainId: 8};

  final _plugin = FlutterLocalNotificationsPlugin();

  /// Off on the web and in tests: there is no notification plugin there.
  bool enabled = !kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST');
  Future<void> _queue = Future.value();

  Future<void> _serial(Future<void> Function() job) =>
      _queue = _queue.then((_) => job()).catchError((Object e) => debugPrint('Coach reminder: $e'));

  NotificationDetails _details(String channel, String name, SoundGroup group) => NotificationDetails(
        android: AndroidNotificationDetails(
          NotifSound.channelOf(channel, group),
          name,
          channelDescription: 'Erinnerungen vom Coach',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          playSound: NotifSound.plays(group),
          sound: NotifSound.soundOf(group),
        ),
        iOS: const DarwinNotificationDetails(presentAlert: true, presentBanner: true, presentList: true, presentSound: true),
      );

  /// Replaces every coach reminder with the given plan. Empty lists cancel.
  Future<void> sync({
    required List<DateTime> weighIns,
    required List<DateTime> waist,
    required List<DateTime> training,
    required String trainBody,
  }) =>
      _serial(() async {
        if (!enabled) return;
        await _cancelAll();
        final mode = await reminderMode(_plugin);
        Future<void> put(int id, DateTime at, String title, String body, NotificationDetails d) =>
            _plugin.zonedSchedule(
              id: id,
              title: title,
              body: body,
              scheduledDate: atLocal(at),
              notificationDetails: d,
              androidScheduleMode: mode,
            );

        final weigh = _details('coach_weigh', 'Gewicht', SoundGroup.other);
        for (final (i, at) in weighIns.take(_slots[_weighId]!).indexed) {
          await put(_weighId + i, at, 'Gewicht eintragen', 'Morgens nach dem WC, vor dem Frühstück. Dauert 5 Sekunden.', weigh);
        }
        final measure = _details('coach_waist', 'Bauchumfang', SoundGroup.other);
        for (final (i, at) in waist.take(_slots[_waistId]!).indexed) {
          await put(_waistId + i, at, 'Bauchumfang messen', 'Sonntag ist Messtag: Maßband auf Nabelhöhe, ausatmen, ablesen.', measure);
        }
        final train = _details('coach_train', 'Training', SoundGroup.train);
        for (final (i, at) in training.take(_slots[_trainId]!).indexed) {
          await put(_trainId + i, at, 'Zeit fürs Training', trainBody, train);
        }
      });

  Future<void> cancelAll() => _serial(_cancelAll);

  Future<void> _cancelAll() async {
    if (!enabled) return;
    for (final MapEntry(key: base, value: n) in _slots.entries) {
      for (var i = 0; i < n; i++) {
        try {
          await _plugin.cancel(id: base + i);
        } catch (_) {}
      }
    }
  }
}
