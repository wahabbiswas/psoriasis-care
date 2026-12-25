import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/disclaimer_screen.dart';
import 'screens/home_shell.dart';
import 'services/database_helper.dart';
import 'services/firebase_bootstrap.dart';
import 'services/firebase_tips_service.dart';
import 'services/notification_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';
import 'utils/constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await SettingsService.instance.init();
  await DatabaseHelper.instance.database;

  final firebaseReady = await FirebaseBootstrap.initialize();
  if (firebaseReady) {
    FirebaseTipsService.instance.startAuthListener();
  }

  try {
    await NotificationService.instance.init();
    if (SettingsService.instance.backupReminderEnabled) {
      await NotificationService.instance.scheduleBackupReminder();
    }
  } catch (_) {
    // Allow app launch even if notification initialization fails on a device.
  }

  runApp(const PsoriasisCareApp());
}

class PsoriasisCareApp extends StatelessWidget {
  const PsoriasisCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    final accepted = SettingsService.instance.disclaimerAccepted;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: SettingsService.instance.themeModeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: '${AppConstants.appNameBn} (${AppConstants.appNameEn})',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          locale: const Locale('bn', 'BD'),
          supportedLocales: const [
            Locale('bn', 'BD'),
            Locale('en', 'US'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            final brightness = Theme.of(context).brightness;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: AppTheme.overlayStyleFor(brightness),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: accepted
              ? const HomeShell()
              : const DisclaimerScreen(isGate: true),
        );
      },
    );
  }
}
