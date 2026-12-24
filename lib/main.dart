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
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final palette = context.palette;
            final overlay = SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
              statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
              systemNavigationBarColor: palette.surface,
              systemNavigationBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
            );
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlay,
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
