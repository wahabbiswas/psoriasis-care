import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/disclaimer_screen.dart';
import 'screens/home_shell.dart';
import 'services/database_helper.dart';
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

  try {
    await NotificationService.instance.init();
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

    return MaterialApp(
      title: '${AppConstants.appNameBn} (${AppConstants.appNameEn})',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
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
      home: accepted
          ? const HomeShell()
          : const DisclaimerScreen(isGate: true),
    );
  }
}
