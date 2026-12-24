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
}
