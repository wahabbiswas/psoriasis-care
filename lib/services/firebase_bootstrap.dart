import 'package:firebase_core/firebase_core.dart';

/// Optional Firebase bootstrap configured via `--dart-define` build variables
/// or native `android/app/google-services.json` when present locally.
///
/// Zero project secrets or credentials are hardcoded in source control.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static const String _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String _messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String _storageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  static bool _initialized = false;

  static bool get hasDartDefineConfig =>
      _apiKey.isNotEmpty &&
      _appId.isNotEmpty &&
      _messagingSenderId.isNotEmpty &&
      _projectId.isNotEmpty;

  static bool get isInitialized => _initialized;

  static Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      if (Firebase.apps.isNotEmpty) {
        _initialized = true;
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
        return true;
      }

      // Supports builds where android/app/google-services.json is supplied locally.
      await Firebase.initializeApp();
      _initialized = true;
      return true;
    } catch (_) {
      // Firebase is optional: keep the offline-first app running cleanly.
      _initialized = false;
      return false;
    }
  }
}
