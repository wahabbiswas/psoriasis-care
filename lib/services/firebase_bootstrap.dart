import 'package:firebase_core/firebase_core.dart';

/// Optional Firebase bootstrap configured via `--dart-define` build variables
/// or native `android/app/google-services.json` when present locally.
///
/// Zero project secrets or credentials are hardcoded in source control.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static const String keyApiKey = 'FIREBASE_API_KEY';
  static const String keyAppId = 'FIREBASE_APP_ID';
  static const String keyMessagingSenderId = 'FIREBASE_MESSAGING_SENDER_ID';
  static const String keyProjectId = 'FIREBASE_PROJECT_ID';
  static const String keyStorageBucket = 'FIREBASE_STORAGE_BUCKET';

  static const List<String> requiredConfigKeys = [
    keyApiKey,
    keyAppId,
    keyMessagingSenderId,
    keyProjectId,
  ];

  static const String _rawApiKey = String.fromEnvironment(keyApiKey);
  static const String _rawAppId = String.fromEnvironment(keyAppId);
  static const String _rawMessagingSenderId =
      String.fromEnvironment(keyMessagingSenderId);
  static const String _rawProjectId = String.fromEnvironment(keyProjectId);
  static const String _rawStorageBucket =
      String.fromEnvironment(keyStorageBucket);

  static String get _apiKey => _rawApiKey.trim();
  static String get _appId => _rawAppId.trim();
  static String get _messagingSenderId => _rawMessagingSenderId.trim();
  static String get _projectId => _rawProjectId.trim();
  static String get _storageBucket => _rawStorageBucket.trim();

  static bool _initialized = false;
  static String _initStatus = 'missing_config';
  static String _initErrorDetail = '';

  /// Pure helper returning names of empty required `FIREBASE_*` keys.
  /// Never returns or exposes secret values.
  static List<String> computeMissingKeys({
    required String apiKey,
    required String appId,
    required String messagingSenderId,
    required String projectId,
  }) {
    final missing = <String>[];
    if (apiKey.trim().isEmpty) missing.add(keyApiKey);
    if (appId.trim().isEmpty) missing.add(keyAppId);
    if (messagingSenderId.trim().isEmpty) missing.add(keyMessagingSenderId);
    if (projectId.trim().isEmpty) missing.add(keyProjectId);
    return missing;
  }

  static List<String> get missingRequiredKeys => computeMissingKeys(
        apiKey: _apiKey,
        appId: _appId,
        messagingSenderId: _messagingSenderId,
        projectId: _projectId,
      );

  static bool get hasStorageBucket => _storageBucket.isNotEmpty;

  static bool get hasDartDefineConfig => missingRequiredKeys.isEmpty;

  static bool get isInitialized => _initialized;

  /// Non-secret initialization state: `ready`, `missing_config`, or `init_failed`.
  static String get initStatus => _initStatus;

  /// Safe non-secret error code/type when `initStatus == 'init_failed'`.
  static String get initErrorDetail => _initErrorDetail;

  static Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      if (Firebase.apps.isNotEmpty) {
        _initialized = true;
        _initStatus = 'ready';
        _initErrorDetail = '';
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
        _initErrorDetail = '';
        return true;
      }

      // Supports builds where android/app/google-services.json is supplied locally.
      await Firebase.initializeApp();
      _initialized = true;
      _initStatus = 'ready';
      _initErrorDetail = '';
      return true;
    } on FirebaseException catch (e) {
      if (e.code == 'duplicate-app' && Firebase.apps.isNotEmpty) {
        _initialized = true;
        _initStatus = 'ready';
        _initErrorDetail = '';
        return true;
      }
      _initialized = false;
      _initStatus = hasDartDefineConfig ? 'init_failed' : 'missing_config';
      final msg = (e.message ?? '').trim();
      _initErrorDetail = msg.isNotEmpty ? '${e.code}: $msg' : e.code;
      return false;
    } catch (e) {
      // Firebase is optional: keep the offline-first app running cleanly.
      _initialized = false;
      _initStatus = hasDartDefineConfig ? 'init_failed' : 'missing_config';
      _initErrorDetail = e.runtimeType.toString();
      return false;
    }
  }
}
