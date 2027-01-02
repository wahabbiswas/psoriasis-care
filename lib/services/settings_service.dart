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
  static const String _keyBackupReminderDays = 'backup_reminder_days';
  static const String _keyGoogleEmail = 'google_email';
  static const String _keyGoogleDisplayName = 'google_display_name';
  static const String _keyLastBackupTime = 'last_backup_time';
  static const String _keyLastBackupSizeBytes = 'last_backup_size_bytes';
  static const String _keyCachedPublicTipsJson = 'cached_public_tips_json';
  static const String _keyCachedPublicTipsFetchedAt =
      'cached_public_tips_fetched_at';
  static const String _keyAppLanguage = 'app_language';

  static const List<int> backupReminderFrequencyOptions = [1, 3, 7, 30];
  static const List<String> supportedLanguageCodes = ['bn', 'en'];

  final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.system);

  final ValueNotifier<String> languageNotifier = ValueNotifier<String>('bn');

  Box<dynamic>? _box;

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<dynamic>(_boxName);
    themeModeNotifier.value = _readThemeMode();
    languageNotifier.value = _readLanguageCode();
  }

  Box<dynamic> get _requireBox {
    final box = _box;
    if (box == null || !box.isOpen) {
      throw StateError('SettingsService is not initialized.');
    }
    return box;
  }

  String _readLanguageCode() {
    final raw = (_requireBox.get(_keyAppLanguage) as String?)?.trim();
    if (raw == 'en') return 'en';
    return 'bn';
  }

  bool get hasSavedLanguage {
    final raw = (_requireBox.get(_keyAppLanguage) as String?)?.trim();
    return raw == 'bn' || raw == 'en';
  }

  String get languageCode => _readLanguageCode();

  bool get isEnglish => languageCode == 'en';

  Future<void> setLanguage(String code) async {
    final normalized = code.trim().toLowerCase() == 'en' ? 'en' : 'bn';
    await _requireBox.put(_keyAppLanguage, normalized);
    languageNotifier.value = normalized;
  }

  ThemeMode _readThemeMode() {
    final raw = _requireBox.get(_keyThemeMode, defaultValue: 'system') as String;
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  ThemeMode get themeMode => _readThemeMode();

  Future<void> setThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _requireBox.put(_keyThemeMode, value);
    themeModeNotifier.value = mode;
  }

  bool get backupReminderEnabled =>
      _requireBox.get(_keyBackupReminderEnabled, defaultValue: false) as bool;

  Future<void> setBackupReminderEnabled(bool value) async {
    await _requireBox.put(_keyBackupReminderEnabled, value);
  }

  int get backupReminderDays {
    final raw =
        (_requireBox.get(_keyBackupReminderDays, defaultValue: 7) as num)
            .toInt();
    return backupReminderFrequencyOptions.contains(raw) ? raw : 7;
  }

  Future<void> setBackupReminderDays(int days) async {
    final normalized = backupReminderFrequencyOptions.contains(days) ? days : 7;
    await _requireBox.put(_keyBackupReminderDays, normalized);
  }

  DateTime? get nextBackupDueDate {
    if (!backupReminderEnabled) return null;
    final last = lastBackupTime;
    if (last == null) return DateTime.now();
    return last.add(Duration(days: backupReminderDays));
  }

  bool get isBackupOverdue {
    if (!backupReminderEnabled) return false;
    final last = lastBackupTime;
    if (last == null) return true;
    return DateTime.now().difference(last).inDays >= backupReminderDays;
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

  String get cachedPublicTipsJson =>
      _requireBox.get(_keyCachedPublicTipsJson, defaultValue: '') as String;

  DateTime? get cachedPublicTipsFetchedAt {
    final raw = _requireBox.get(_keyCachedPublicTipsFetchedAt) as String?;
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> setCachedPublicTips({
    required String jsonBody,
    required DateTime fetchedAt,
  }) async {
    await _requireBox.put(_keyCachedPublicTipsJson, jsonBody);
    await _requireBox.put(
      _keyCachedPublicTipsFetchedAt,
      fetchedAt.toIso8601String(),
    );
  }
}
