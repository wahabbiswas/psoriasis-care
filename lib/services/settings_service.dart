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
  static const String _keyGoogleEmail = 'google_email';
  static const String _keyGoogleDisplayName = 'google_display_name';
  static const String _keyLastBackupTime = 'last_backup_time';
  static const String _keyLastBackupSizeBytes = 'last_backup_size_bytes';

  Box<dynamic>? _box;

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<dynamic>(_boxName);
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
