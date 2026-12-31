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
import 'widgets/language_picker_sheet.dart';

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
    final hasLanguage = SettingsService.instance.hasSavedLanguage;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: SettingsService.instance.themeModeNotifier,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<String>(
          valueListenable: SettingsService.instance.languageNotifier,
          builder: (context, langCode, _) {
            final locale = langCode == 'en'
                ? const Locale('en', 'US')
                : const Locale('bn', 'BD');
            return MaterialApp(
              title: '${AppConstants.appNameBn} (${AppConstants.appNameEn})',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightThemeFor(langCode),
              darkTheme: AppTheme.darkThemeFor(langCode),
              themeMode: themeMode,
              locale: locale,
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
              home: hasLanguage
                  ? (accepted
                      ? const HomeShell()
                      : const DisclaimerScreen(isGate: true))
                  : _FirstLaunchLanguageGate(disclaimerAccepted: accepted),
            );
          },
        );
      },
    );
  }
}

/// Shows the compact Bengali/English bottom sheet once on first launch when no
/// saved language exists in Hive, then enters the app immediately on selection.
class _FirstLaunchLanguageGate extends StatefulWidget {
  final bool disclaimerAccepted;

  const _FirstLaunchLanguageGate({required this.disclaimerAccepted});

  @override
  State<_FirstLaunchLanguageGate> createState() =>
      _FirstLaunchLanguageGateState();
}

class _FirstLaunchLanguageGateState extends State<_FirstLaunchLanguageGate> {
  bool _sheetScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_sheetScheduled && mounted) {
        _sheetScheduled = true;
        _promptLanguage();
      }
    });
  }

  Future<void> _promptLanguage() async {
    await LanguagePickerSheet.show(context, isFirstLaunch: true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => widget.disclaimerAccepted
            ? const HomeShell()
            : const DisclaimerScreen(isGate: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: p.border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    AppConstants.appLogoAsset,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppConstants.appNameBn,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: p.primaryDark,
                ),
              ),
              Text(
                AppConstants.appNameEn,
                style: TextStyle(
                  fontSize: 14,
                  color: p.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
