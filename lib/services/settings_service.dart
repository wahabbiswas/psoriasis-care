import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class SettingsService {
  static final SettingsService instance = SettingsService._internal();
  SettingsService._internal();

  static const String _boxName = 'app_settings';
  static const String _keyDisclaimerAccepted = 'disclaimer_accepted';
  static const String _keyUserName = 'user_name';
  static const String _keyDoctorName = 'doctor_name';
  static const String _keyDoctorPhone = 'doctor_phone';
  static const String _keyNotificationsEnabled = 'notifications_enabled';
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyBackupReminderEnabled = 'backup_reminder_enabled';
  static const String _keyBackupReminderFrequencyDays =
      'backup_reminder_frequency_days';
  static const String _keyGoogleEmail = 'google_email';
  static const String _keyGoogleDisplayName = 'google_display_name';
  static const String _keyLastBackupTime = 'last_backup_time';
  static const String _keyLastBackupSizeBytes = 'last_backup_size_bytes';

  Box<dynamic>? _box;

  final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.system);

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<dynamic>(_boxName);
    themeModeNotifier.value = themeMode;
  }

  Box<dynamic> get _requireBox {
    final box = _box;
    if (box == null || !box.isOpen) {
      throw StateError('SettingsService is not initialized.');
    }
    return box;
  }

  bool get disclaimerAccepted =>
      _requireBox.get(_keyDisclaimerAccepted, defaultValue: false) as bool;

  Future<void> setDisclaimerAccepted(bool value) async {
    await _requireBox.put(_keyDisclaimerAccepted, value);
  }

  String get userName => _requireBox.get(_keyUserName, defaultValue: '') as String;

  Future<void> setUserName(String value) async {
    await _requireBox.put(_keyUserName, value.trim());
  }

  String get doctorName => _requireBox.get(_keyDoctorName, defaultValue: '') as String;

  Future<void> setDoctorName(String value) async {
    await _requireBox.put(_keyDoctorName, value.trim());
  }

  String get doctorPhone => _requireBox.get(_keyDoctorPhone, defaultValue: '') as String;

  Future<void> setDoctorPhone(String value) async {
    await _requireBox.put(_keyDoctorPhone, value.trim());
  }

  bool get notificationsEnabled =>
      _requireBox.get(_keyNotificationsEnabled, defaultValue: true) as bool;

  Future<void> setNotificationsEnabled(bool value) async {
    await _requireBox.put(_keyNotificationsEnabled, value);
  }

  ThemeMode get themeMode {
    final raw =
        _requireBox.get(_keyThemeMode, defaultValue: 'system') as String;
    return _parseThemeMode(raw);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _requireBox.put(_keyThemeMode, raw);
    themeModeNotifier.value = mode;
  }

  ThemeMode _parseThemeMode(String raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  bool get backupReminderEnabled =>
      _requireBox.get(_keyBackupReminderEnabled, defaultValue: false) as bool;

  Future<void> setBackupReminderEnabled(bool value) async {
    await _requireBox.put(_keyBackupReminderEnabled, value);
  }

  int get backupReminderFrequencyDays {
    final raw =
        (_requireBox.get(_keyBackupReminderFrequencyDays, defaultValue: 7)
                as num)
            .toInt();
    if (raw == 1 || raw == 7 || raw == 30) return raw;
    return 7;
  }

  Future<void> setBackupReminderFrequencyDays(int days) async {
    final normalized = (days == 1 || days == 7 || days == 30) ? days : 7;
    await _requireBox.put(_keyBackupReminderFrequencyDays, normalized);
  }

  String get googleEmail =>
      _requireBox.get(_keyGoogleEmail, defaultValue: '') as String;

  String get googleDisplayName =>
      _requireBox.get(_keyGoogleDisplayName, defaultValue: '') as String;

  Future<void> setGoogleAccount({
    required String email,
    required String displayName,
  }) async {
    await _requireBox.put(_keyGoogleEmail, email.trim());
    await _requireBox.put(_keyGoogleDisplayName, displayName.trim());
  }

  Future<void> clearGoogleAccount() async {
    await _requireBox.delete(_keyGoogleEmail);
    await _requireBox.delete(_keyGoogleDisplayName);
  }

  DateTime? get lastBackupTime {
    final raw = _requireBox.get(_keyLastBackupTime) as String?;
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  int get lastBackupSizeBytes =>
      (_requireBox.get(_keyLastBackupSizeBytes, defaultValue: 0) as num).toInt();

  Future<void> setLastBackupMeta({
    required DateTime timestamp,
    required int sizeBytes,
  }) async {
    await _requireBox.put(_keyLastBackupTime, timestamp.toIso8601String());
    await _requireBox.put(_keyLastBackupSizeBytes, sizeBytes);
  }

  Map<String, dynamic> exportProfileMap() {
    return {
      'user_name': userName,
      'doctor_name': doctorName,
      'doctor_phone': doctorPhone,
      'notifications_enabled': notificationsEnabled,
    };
  }

  Future<void> applyProfileMap(Map<String, dynamic> map) async {
    if (map.containsKey('user_name')) {
      await setUserName((map['user_name'] ?? '').toString());
    }
    if (map.containsKey('doctor_name')) {
      await setDoctorName((map['doctor_name'] ?? '').toString());
    }
    if (map.containsKey('doctor_phone')) {
      await setDoctorPhone((map['doctor_phone'] ?? '').toString());
    }
    if (map['notifications_enabled'] is bool) {
      await setNotificationsEnabled(map['notifications_enabled'] as bool);
    }
  }
}
