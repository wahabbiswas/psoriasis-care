import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/medication.dart';
import 'settings_service.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const String _channelId = 'medication_reminders_bn';
  static const String _channelName = 'ওষুধের রিমাইন্ডার';
  static const String _channelDesc =
      'নির্ধারিত সময়ে সোরিয়াসিসের ওষুধ ও মলম ব্যবহারের অফলাইন রিমাইন্ডার।';

  Future<void> init() async {
    if (_initialized || kIsWeb) return;

    tz.initializeTimeZones();
    try {
      final localTzName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTzName));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
    }

    const androidSettings = AndroidInitializationSettings('ic_notification');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(initSettings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.high,
        ),
      );
    }

    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    if (!_initialized) await init();
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return false;
    final granted = await androidPlugin.requestNotificationsPermission();
    return granted ?? false;
  }

  Future<void> scheduleMedicationReminder(Medication med) async {
    if (med.id == null) return;
    if (!_initialized) await init();

    await cancelMedicationReminder(med.id!);

    if (!med.isActive || !SettingsService.instance.notificationsEnabled) {
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_notification',
    );
    const details = NotificationDetails(android: androidDetails);

    final bodyBuffer = StringBuffer();
    if (med.dosage.trim().isNotEmpty) {
      bodyBuffer.write('${med.dosage.trim()} • ');
    }
    bodyBuffer.write(med.type);
    if (med.notes.trim().isNotEmpty) {
      bodyBuffer.write('\n${med.notes.trim()}');
    }
    final title = 'ওষুধের সময়: ${med.name}';
    final body = bodyBuffer.toString();

    if (med.isDaily) {
      final scheduled = _nextDailyInstance(med.hour, med.minute);
      await _plugin.zonedSchedule(
        med.id! * 10,
        title,
        body,
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } else {
      for (final day in med.daysOfWeek) {
        if (day < 1 || day > 7) continue;
        final scheduled = _nextWeekdayInstance(med.hour, med.minute, day);
        await _plugin.zonedSchedule(
          med.id! * 10 + day,
          title,
          body,
          scheduled,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    }
  }

  Future<void> cancelMedicationReminder(int medicationId) async {
    if (!_initialized) await init();
    for (int offset = 0; offset <= 7; offset++) {
      await _plugin.cancel(medicationId * 10 + offset);
    }
  }

  Future<void> cancelAllReminders() async {
    if (!_initialized) await init();
    await _plugin.cancelAll();
  }

  Future<void> rescheduleAll(List<Medication> medications) async {
    await cancelAllReminders();
    if (!SettingsService.instance.notificationsEnabled) return;
    for (final med in medications) {
      if (med.isActive) {
        await scheduleMedicationReminder(med);
      }
    }
  }

  tz.TZDateTime _nextDailyInstance(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextWeekdayInstance(int hour, int minute, int targetWeekday) {
    var scheduled = _nextDailyInstance(hour, minute);
    while (scheduled.weekday != targetWeekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
