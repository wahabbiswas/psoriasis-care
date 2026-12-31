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

  static const String _backupChannelId = 'backup_reminders_bn';
  static const String _backupChannelName = 'ব্যাকআপ রিমাইন্ডার';
  static const String _backupChannelDesc =
      'নিয়মিত Google Drive ব্যাকআপ নেওয়ার জন্য অফলাইন রিমাইন্ডার।';
  static const int _backupNotificationId = 900001;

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
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _backupChannelId,
          _backupChannelName,
          description: _backupChannelDesc,
          importance: Importance.defaultImportance,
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
    if (SettingsService.instance.notificationsEnabled) {
      for (final med in medications) {
        if (med.isActive) {
          await scheduleMedicationReminder(med);
        }
      }
    }
    if (SettingsService.instance.backupReminderEnabled) {
      await scheduleBackupReminder();
    }
  }

  Future<void> cancelBackupReminder() async {
    if (!_initialized) await init();
    await _plugin.cancel(_backupNotificationId);
  }

  Future<void> scheduleBackupReminder() async {
    if (kIsWeb) return;
    if (!_initialized) await init();
    await cancelBackupReminder();

    final settings = SettingsService.instance;
    if (!settings.backupReminderEnabled) return;

    final days = settings.backupReminderDays;
    final lastBackup = settings.lastBackupTime;
    final now = tz.TZDateTime.now(tz.local);

    tz.TZDateTime scheduled;
    DateTimeComponents? matchComponents;
    if (days == 1) {
      scheduled = _nextDailyInstance(10, 0);
      matchComponents = DateTimeComponents.time;
    } else if (lastBackup == null) {
      scheduled = _nextDailyInstance(10, 0);
      if (days == 7) {
        matchComponents = DateTimeComponents.dayOfWeekAndTime;
      }
    } else {
      final due = lastBackup.add(Duration(days: days));
      final candidate =
          tz.TZDateTime(tz.local, due.year, due.month, due.day, 10, 0);
      scheduled = candidate.isAfter(now) ? candidate : _nextDailyInstance(10, 0);
      if (days == 7) {
        matchComponents = DateTimeComponents.dayOfWeekAndTime;
      }
    }

    const androidDetails = AndroidNotificationDetails(
      _backupChannelId,
      _backupChannelName,
      channelDescription: _backupChannelDesc,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: 'ic_notification',
    );
    const details = NotificationDetails(android: androidDetails);

    await _plugin.zonedSchedule(
      _backupNotificationId,
      'ব্যাকআপ রিমাইন্ডার',
      'আপনার সোরিয়াসিস সহায়িকা তথ্য নিরাপদ রাখতে Google Drive-এ ব্যাকআপ নিন।',
      scheduled,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: matchComponents,
    );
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
