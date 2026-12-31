import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Light-mode static palette retained for printable PDF export and defaults.
class AppColors {
  static const Color primary = Color(0xFF0F6B6E);
  static const Color primaryDark = Color(0xFF0A4E50);
  static const Color primaryLight = Color(0xFFE0F2F1);
  static const Color primarySoft = Color(0xFFF0F8F7);

  static const Color accent = Color(0xFFC88A2E);
  static const Color accentLight = Color(0xFFFDF3E1);
  static const Color accentText = Color(0xFF6B4810);
  static const Color accentTextStrong = Color(0xFF5C3D0C);

  static const Color background = Color(0xFFF6F8F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFDFE8E6);

  static const Color textPrimary = Color(0xFF1A2B2B);
  static const Color textSecondary = Color(0xFF5A6F6E);
  static const Color textMuted = Color(0xFF8A9D9C);

  static const Color severityLow = Color(0xFF2E8B6E);
  static const Color severityLowBg = Color(0xFFE6F4EE);
  static const Color severityModerate = Color(0xFFD4942A);
  static const Color severityModerateBg = Color(0xFFFDF3E0);
  static const Color severityHigh = Color(0xFFC9544D);
  static const Color severityHighBg = Color(0xFFFBEDEB);

  static const Color danger = Color(0xFFB93E37);
  static const Color info = Color(0xFF2B6CB0);
  static const Color infoBg = Color(0xFFEBF4FF);

  static Color forSeverity(double score) {
    if (score <= 3.5) return severityLow;
    if (score <= 6.5) return severityModerate;
    return severityHigh;
  }

  static Color bgForSeverity(double score) {
    if (score <= 3.5) return severityLowBg;
    if (score <= 6.5) return severityModerateBg;
    return severityHighBg;
  }
}

/// Brightness-aware color tokens for Light and Dark modes.
class AppPalette extends ThemeExtension<AppPalette> {
  final Color primary;
  final Color onPrimary;
  final Color primaryDark;
  final Color primaryLight;
  final Color primarySoft;

  final Color accent;
  final Color accentLight;
  final Color accentText;
  final Color accentTextStrong;

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  final Color severityLow;
  final Color severityLowBg;
  final Color severityModerate;
  final Color severityModerateBg;
  final Color severityHigh;
  final Color severityHighBg;

  final Color danger;
  final Color info;
  final Color infoBg;

  final Color heroStart;
  final Color heroEnd;
  final Color heroSubtext;

  final Color tooltipBg;
  final Color tooltipFg;
  final Color snackBarBg;
  final Color snackBarFg;

  const AppPalette({
    required this.primary,
    required this.onPrimary,
    required this.primaryDark,
    required this.primaryLight,
    required this.primarySoft,
    required this.accent,
    required this.accentLight,
    required this.accentText,
    required this.accentTextStrong,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.severityLow,
    required this.severityLowBg,
    required this.severityModerate,
    required this.severityModerateBg,
    required this.severityHigh,
    required this.severityHighBg,
    required this.danger,
    required this.info,
    required this.infoBg,
    required this.heroStart,
    required this.heroEnd,
    required this.heroSubtext,
    required this.tooltipBg,
    required this.tooltipFg,
    required this.snackBarBg,
    required this.snackBarFg,
  });

  static const AppPalette light = AppPalette(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryDark: AppColors.primaryDark,
    primaryLight: AppColors.primaryLight,
    primarySoft: AppColors.primarySoft,
    accent: AppColors.accent,
    accentLight: AppColors.accentLight,
    accentText: AppColors.accentText,
    accentTextStrong: AppColors.accentTextStrong,
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceElevated: AppColors.surface,
    border: AppColors.border,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    severityLow: AppColors.severityLow,
    severityLowBg: AppColors.severityLowBg,
    severityModerate: AppColors.severityModerate,
    severityModerateBg: AppColors.severityModerateBg,
    severityHigh: AppColors.severityHigh,
    severityHighBg: AppColors.severityHighBg,
    danger: AppColors.danger,
    info: AppColors.info,
    infoBg: AppColors.infoBg,
    heroStart: AppColors.primary,
    heroEnd: AppColors.primaryDark,
    heroSubtext: Color(0xFFD9F0EE),
    tooltipBg: AppColors.textPrimary,
    tooltipFg: Colors.white,
    snackBarBg: AppColors.textPrimary,
    snackBarFg: Colors.white,
  );

  static const AppPalette dark = AppPalette(
    primary: Color(0xFF4CB7B4),
    onPrimary: Color(0xFF072323),
    primaryDark: Color(0xFF8ADAD7),
    primaryLight: Color(0xFF1A3B3C),
    primarySoft: Color(0xFF162A2B),
    accent: Color(0xFFE2A94F),
    accentLight: Color(0xFF332613),
    accentText: Color(0xFFF1CA85),
    accentTextStrong: Color(0xFFF8DDA6),
    background: Color(0xFF0E1616),
    surface: Color(0xFF162121),
    surfaceElevated: Color(0xFF1C2B2B),
    border: Color(0xFF283C3C),
    textPrimary: Color(0xFFE7F0EF),
    textSecondary: Color(0xFFA8BDBC),
    textMuted: Color(0xFF7B9493),
    severityLow: Color(0xFF4DC19B),
    severityLowBg: Color(0xFF143229),
    severityModerate: Color(0xFFE8AF4F),
    severityModerateBg: Color(0xFF332713),
    severityHigh: Color(0xFFEE7D75),
    severityHighBg: Color(0xFF3A1E1D),
    danger: Color(0xFFF07167),
    info: Color(0xFF68A8EE),
    infoBg: Color(0xFF172B42),
    heroStart: Color(0xFF125A5D),
    heroEnd: Color(0xFF0B3739),
    heroSubtext: Color(0xFFCDE9E7),
    tooltipBg: Color(0xFF283E3E),
    tooltipFg: Color(0xFFF1F7F7),
    snackBarBg: Color(0xFF253737),
    snackBarFg: Color(0xFFEEF5F4),
  );

  Color forSeverity(double score) {
    if (score <= 3.5) return severityLow;
    if (score <= 6.5) return severityModerate;
    return severityHigh;
  }

  Color bgForSeverity(double score) {
    if (score <= 3.5) return severityLowBg;
    if (score <= 6.5) return severityModerateBg;
    return severityHighBg;
  }

  @override
  AppPalette copyWith({
    Color? primary,
    Color? onPrimary,
    Color? primaryDark,
    Color? primaryLight,
    Color? primarySoft,
    Color? accent,
    Color? accentLight,
    Color? accentText,
    Color? accentTextStrong,
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? severityLow,
    Color? severityLowBg,
    Color? severityModerate,
    Color? severityModerateBg,
    Color? severityHigh,
    Color? severityHighBg,
    Color? danger,
    Color? info,
    Color? infoBg,
    Color? heroStart,
    Color? heroEnd,
    Color? heroSubtext,
    Color? tooltipBg,
    Color? tooltipFg,
    Color? snackBarBg,
    Color? snackBarFg,
  }) {
    return AppPalette(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryDark: primaryDark ?? this.primaryDark,
      primaryLight: primaryLight ?? this.primaryLight,
      primarySoft: primarySoft ?? this.primarySoft,
      accent: accent ?? this.accent,
      accentLight: accentLight ?? this.accentLight,
      accentText: accentText ?? this.accentText,
      accentTextStrong: accentTextStrong ?? this.accentTextStrong,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      severityLow: severityLow ?? this.severityLow,
      severityLowBg: severityLowBg ?? this.severityLowBg,
      severityModerate: severityModerate ?? this.severityModerate,
      severityModerateBg: severityModerateBg ?? this.severityModerateBg,
      severityHigh: severityHigh ?? this.severityHigh,
      severityHighBg: severityHighBg ?? this.severityHighBg,
      danger: danger ?? this.danger,
      info: info ?? this.info,
      infoBg: infoBg ?? this.infoBg,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
      heroSubtext: heroSubtext ?? this.heroSubtext,
      tooltipBg: tooltipBg ?? this.tooltipBg,
      tooltipFg: tooltipFg ?? this.tooltipFg,
      snackBarBg: snackBarBg ?? this.snackBarBg,
      snackBarFg: snackBarFg ?? this.snackBarFg,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return AppPalette(
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      primaryDark: l(primaryDark, other.primaryDark),
      primaryLight: l(primaryLight, other.primaryLight),
      primarySoft: l(primarySoft, other.primarySoft),
      accent: l(accent, other.accent),
      accentLight: l(accentLight, other.accentLight),
      accentText: l(accentText, other.accentText),
      accentTextStrong: l(accentTextStrong, other.accentTextStrong),
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceElevated: l(surfaceElevated, other.surfaceElevated),
      border: l(border, other.border),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textMuted: l(textMuted, other.textMuted),
      severityLow: l(severityLow, other.severityLow),
      severityLowBg: l(severityLowBg, other.severityLowBg),
      severityModerate: l(severityModerate, other.severityModerate),
      severityModerateBg: l(severityModerateBg, other.severityModerateBg),
      severityHigh: l(severityHigh, other.severityHigh),
      severityHighBg: l(severityHighBg, other.severityHighBg),
      danger: l(danger, other.danger),
      info: l(info, other.info),
      infoBg: l(infoBg, other.infoBg),
      heroStart: l(heroStart, other.heroStart),
      heroEnd: l(heroEnd, other.heroEnd),
      heroSubtext: l(heroSubtext, other.heroSubtext),
      tooltipBg: l(tooltipBg, other.tooltipBg),
      tooltipFg: l(tooltipFg, other.tooltipFg),
      snackBarBg: l(snackBarBg, other.snackBarBg),
      snackBarFg: l(snackBarFg, other.snackBarFg),
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}

class AppTheme {
  /// Legacy Bengali font family retained for PDF export HarfBuzz shaping.
  static const String fontFamily = 'HindSiliguri';
  static const String notoBengaliFontFamily = 'NotoSansBengali';
  static const String englishFontFamily = 'Inter';

  static const List<String> bnFontFamilyFallback = [
    fontFamily,
    englishFontFamily,
    'sans-serif',
  ];

  static const List<String> enFontFamilyFallback = [
    notoBengaliFontFamily,
    fontFamily,
    'sans-serif',
  ];

  static String fontFamilyFor(String langCode) =>
      langCode == 'en' ? englishFontFamily : notoBengaliFontFamily;

  static List<String> fontFamilyFallbackFor(String langCode) =>
      langCode == 'en' ? enFontFamilyFallback : bnFontFamilyFallback;

  static SystemUiOverlayStyle overlayStyleFor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: palette.surface,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarDividerColor: palette.border,
    );
  }

  static ThemeData get lightTheme => lightThemeFor('bn');

  static ThemeData get darkTheme => darkThemeFor('bn');

  static ThemeData lightThemeFor(String langCode) =>
      _buildTheme(AppPalette.light, Brightness.light, langCode: langCode);

  static ThemeData darkThemeFor(String langCode) =>
      _buildTheme(AppPalette.dark, Brightness.dark, langCode: langCode);

  static ThemeData _buildTheme(
    AppPalette p,
    Brightness brightness, {
    String langCode = 'bn',
  }) {
    final isDark = brightness == Brightness.dark;
    final primaryFont = fontFamilyFor(langCode);
    final fallbackFonts = fontFamilyFallbackFor(langCode);
    final baseScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    );
    final colorScheme = baseScheme.copyWith(
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primaryLight,
      onPrimaryContainer: p.primaryDark,
      secondary: p.accent,
      onSecondary: isDark ? const Color(0xFF2B1C06) : Colors.white,
      secondaryContainer: p.accentLight,
      onSecondaryContainer: p.accentTextStrong,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      surfaceContainerHighest: p.surfaceElevated,
      surfaceContainerHigh: p.surfaceElevated,
      surfaceContainer: p.surface,
      surfaceContainerLow: p.background,
      outline: p.border,
      outlineVariant: p.border,
      error: p.danger,
      onError: isDark ? const Color(0xFF2B0B09) : Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      extensions: [p],
      fontFamily: primaryFont,
      fontFamilyFallback: fallbackFonts,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        systemOverlayStyle: overlayStyleFor(brightness),
        titleTextStyle: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
          height: 1.35,
        ),
        iconTheme: IconThemeData(color: p.textPrimary),
      ),
      cardTheme: CardTheme(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border, width: 1),
        ),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: p.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        titleTextStyle: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: p.textPrimary,
          height: 1.35,
        ),
        contentTextStyle: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 14.5,
          color: p.textSecondary,
          height: 1.5,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surfaceElevated,
        modalBackgroundColor: p.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.textMuted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: p.border),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: p.heroStart,
        headerForegroundColor: Colors.white,
        dividerColor: p.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: p.surfaceElevated,
        dialBackgroundColor: p.primarySoft,
        hourMinuteColor: p.primaryLight,
        hourMinuteTextColor: p.primaryDark,
        entryModeIconColor: p.primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          disabledBackgroundColor: p.border,
          disabledForegroundColor: p.textMuted,
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontFamily: primaryFont,
            fontFamilyFallback: fallbackFonts,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.primary,
          side: BorderSide(color: p.primary, width: 1.2),
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontFamily: primaryFont,
            fontFamilyFallback: fallbackFonts,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          textStyle: TextStyle(
            fontFamily: primaryFont,
            fontFamilyFallback: fallbackFonts,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        elevation: 3,
        extendedTextStyle: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.primary, width: 1.5),
        ),
        labelStyle: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          color: p.textSecondary,
        ),
        hintStyle: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          color: p.textMuted,
        ),
        prefixIconColor: p.textSecondary,
        suffixIconColor: p.textSecondary,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.primaryLight,
        checkmarkColor: p.primaryDark,
        side: BorderSide(color: p.border),
        labelStyle: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: p.textPrimary,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: p.primaryDark,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return p.primaryLight;
            }
            return p.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return p.primaryDark;
            }
            return p.textSecondary;
          }),
          side: WidgetStateProperty.all(BorderSide(color: p.border)),
          textStyle: WidgetStateProperty.all(
            TextStyle(
              fontFamily: primaryFont,
              fontFamilyFallback: fallbackFonts,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return p.onPrimary;
          }
          return p.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return p.primary;
          }
          return p.surfaceElevated;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return p.border;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return p.primary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(p.onPrimary),
        side: BorderSide(color: p.textMuted, width: 1.5),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.textSecondary,
        textColor: p.textPrimary,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.primaryLight,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontFamily: primaryFont,
              fontFamilyFallback: fallbackFonts,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: p.primaryDark,
            );
          }
          return TextStyle(
            fontFamily: primaryFont,
            fontFamilyFallback: fallbackFonts,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: p.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: p.primaryDark, size: 24);
          }
          return IconThemeData(color: p.textSecondary, size: 23);
        }),
      ),
      dividerTheme: DividerThemeData(
        color: p.border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.snackBarBg,
        contentTextStyle: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 14,
          color: p.snackBarFg,
          height: 1.48,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.primary,
        linearTrackColor: p.primaryLight,
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: p.textPrimary,
          height: 1.35,
        ),
        titleLarge: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
          height: 1.35,
        ),
        titleMedium: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
          height: 1.4,
        ),
        bodyLarge: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: p.textPrimary,
          height: 1.52,
        ),
        bodyMedium: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: p.textSecondary,
          height: 1.5,
        ),
        bodySmall: TextStyle(
          fontFamily: primaryFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 12.5,
          fontWeight: FontWeight.w400,
          color: p.textMuted,
          height: 1.48,
        ),
      ),
    );
  }
}
