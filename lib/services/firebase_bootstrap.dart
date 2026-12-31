import 'package:firebase_core/firebase_core.dart';

/// Optional Firebase bootstrap configured via `--dart-define` build variables
/// or native `android/app/google-services.json` when present locally.
///
/// Zero project secrets or credentials are hardcoded in source control.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static const String _rawApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _rawAppId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String _rawMessagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String _rawProjectId =
      String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String _rawStorageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  static String get _apiKey => _rawApiKey.trim();
  static String get _appId => _rawAppId.trim();
  static String get _messagingSenderId => _rawMessagingSenderId.trim();
  static String get _projectId => _rawProjectId.trim();
  static String get _storageBucket => _rawStorageBucket.trim();

  static bool _initialized = false;
  static String _initStatus = 'missing_config';

  static bool get hasDartDefineConfig =>
      _apiKey.isNotEmpty &&
      _appId.isNotEmpty &&
      _messagingSenderId.isNotEmpty &&
      _projectId.isNotEmpty;

  static bool get isInitialized => _initialized;

  /// Non-secret initialization state: `ready`, `missing_config`, or `init_failed`.
  static String get initStatus => _initStatus;

  static Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      if (Firebase.apps.isNotEmpty) {
        _initialized = true;
        _initStatus = 'ready';
        return true;
      }

      if (hasDartDefineConfig) {
        await Firebase.initializeApp(
          options: FirebaseOptions(
            apiKey: _apiKey,
            appId: _appId,
            messagingSenderId: _messagingSenderId,
            projectId: _projectId,
            storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
          ),
        );
        _initialized = true;
        _initStatus = 'ready';
        return true;
      }

      // Supports builds where android/app/google-services.json is supplied locally.
      await Firebase.initializeApp();
      _initialized = true;
      _initStatus = 'ready';
      return true;
    } catch (_) {
      // Firebase is optional: keep the offline-first app running cleanly.
      _initialized = false;
      _initStatus = hasDartDefineConfig ? 'init_failed' : 'missing_config';
      return false;
    }
  }
}
