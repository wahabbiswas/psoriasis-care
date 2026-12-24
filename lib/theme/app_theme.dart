import 'package:flutter/material.dart';

/// Static light palette preserved for printable A4 PDF rendering and legacy references.
class AppColors {
  static const Color primary = Color(0xFF0F6B6E);
  static const Color primaryDark = Color(0xFF0A4E50);
  static const Color primaryLight = Color(0xFFE0F2F1);
  static const Color primarySoft = Color(0xFFF0F8F7);

  static const Color accent = Color(0xFFC88A2E);
  static const Color accentLight = Color(0xFFFDF3E1);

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

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color primary;
  final Color primaryDark;
  final Color primaryLight;
  final Color primarySoft;
  final Color onPrimary;

  final Color accent;
  final Color accentLight;
  final Color accentText;
  final Color accentSubtext;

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
  final Color heroButtonBg;
  final Color heroButtonFg;

  final Color tooltipBg;
  final Color tooltipText;

  const AppPalette({
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
    required this.primarySoft,
    required this.onPrimary,
    required this.accent,
    required this.accentLight,
    required this.accentText,
    required this.accentSubtext,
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
    required this.heroButtonBg,
    required this.heroButtonFg,
    required this.tooltipBg,
    required this.tooltipText,
  });

  static const AppPalette light = AppPalette(
    primary: Color(0xFF0F6B6E),
    primaryDark: Color(0xFF0A4E50),
    primaryLight: Color(0xFFE0F2F1),
    primarySoft: Color(0xFFF0F8F7),
    onPrimary: Colors.white,
    accent: Color(0xFFC88A2E),
    accentLight: Color(0xFFFDF3E1),
    accentText: Color(0xFF5C3D0C),
    accentSubtext: Color(0xFF704C13),
    background: Color(0xFFF6F8F7),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    border: Color(0xFFDFE8E6),
    textPrimary: Color(0xFF1A2B2B),
    textSecondary: Color(0xFF5A6F6E),
    textMuted: Color(0xFF8A9D9C),
    severityLow: Color(0xFF2E8B6E),
    severityLowBg: Color(0xFFE6F4EE),
    severityModerate: Color(0xFFD4942A),
    severityModerateBg: Color(0xFFFDF3E0),
    severityHigh: Color(0xFFC9544D),
    severityHighBg: Color(0xFFFBEDEB),
    danger: Color(0xFFB93E37),
    info: Color(0xFF2B6CB0),
    infoBg: Color(0xFFEBF4FF),
    heroStart: Color(0xFF0F6B6E),
    heroEnd: Color(0xFF0A4E50),
    heroSubtext: Color(0xFFD9F0EE),
    heroButtonBg: Colors.white,
    heroButtonFg: Color(0xFF0A4E50),
    tooltipBg: Color(0xFF1A2B2B),
    tooltipText: Colors.white,
  );

  static const AppPalette dark = AppPalette(
    primary: Color(0xFF4DB6AC),
    primaryDark: Color(0xFF80CBC4),
    primaryLight: Color(0xFF1B3A3A),
    primarySoft: Color(0xFF142828),
    onPrimary: Color(0xFF0A2424),
    accent: Color(0xFFE6B566),
    accentLight: Color(0xFF332713),
    accentText: Color(0xFFF6DA9F),
    accentSubtext: Color(0xFFE4C68B),
    background: Color(0xFF0E1616),
    surface: Color(0xFF162121),
    surfaceElevated: Color(0xFF1D2C2C),
    border: Color(0xFF283A3A),
    textPrimary: Color(0xFFE6F0EF),
    textSecondary: Color(0xFFA5B9B8),
    textMuted: Color(0xFF748A89),
    severityLow: Color(0xFF5EC7A5),
    severityLowBg: Color(0xFF143128),
    severityModerate: Color(0xFFEBB45A),
    severityModerateBg: Color(0xFF332612),
    severityHigh: Color(0xFFE67C75),
    severityHighBg: Color(0xFF381E1C),
    danger: Color(0xFFEF6F69),
    info: Color(0xFF73B5F7),
    infoBg: Color(0xFF15293E),
    heroStart: Color(0xFF14595C),
    heroEnd: Color(0xFF0C383A),
    heroSubtext: Color(0xFFCDE9E6),
    heroButtonBg: Color(0xFFE6F2F1),
    heroButtonFg: Color(0xFF0B3A3C),
    tooltipBg: Color(0xFF243838),
    tooltipText: Color(0xFFEAF3F2),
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
    Color? primaryDark,
    Color? primaryLight,
    Color? primarySoft,
    Color? onPrimary,
    Color? accent,
    Color? accentLight,
    Color? accentText,
    Color? accentSubtext,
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
    Color? heroButtonBg,
    Color? heroButtonFg,
    Color? tooltipBg,
    Color? tooltipText,
  }) {
    return AppPalette(
      primary: primary ?? this.primary,
      primaryDark: primaryDark ?? this.primaryDark,
      primaryLight: primaryLight ?? this.primaryLight,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      accentLight: accentLight ?? this.accentLight,
      accentText: accentText ?? this.accentText,
      accentSubtext: accentSubtext ?? this.accentSubtext,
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
      heroButtonBg: heroButtonBg ?? this.heroButtonBg,
      heroButtonFg: heroButtonFg ?? this.heroButtonFg,
      tooltipBg: tooltipBg ?? this.tooltipBg,
      tooltipText: tooltipText ?? this.tooltipText,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentLight: Color.lerp(accentLight, other.accentLight, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      accentSubtext: Color.lerp(accentSubtext, other.accentSubtext, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      severityLow: Color.lerp(severityLow, other.severityLow, t)!,
      severityLowBg: Color.lerp(severityLowBg, other.severityLowBg, t)!,
      severityModerate:
          Color.lerp(severityModerate, other.severityModerate, t)!,
      severityModerateBg:
          Color.lerp(severityModerateBg, other.severityModerateBg, t)!,
      severityHigh: Color.lerp(severityHigh, other.severityHigh, t)!,
      severityHighBg: Color.lerp(severityHighBg, other.severityHighBg, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      heroSubtext: Color.lerp(heroSubtext, other.heroSubtext, t)!,
      heroButtonBg: Color.lerp(heroButtonBg, other.heroButtonBg, t)!,
      heroButtonFg: Color.lerp(heroButtonFg, other.heroButtonFg, t)!,
      tooltipBg: Color.lerp(tooltipBg, other.tooltipBg, t)!,
      tooltipText: Color.lerp(tooltipText, other.tooltipText, t)!,
    );
  }
}

extension AppThemeX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

class AppTheme {
  static const String fontFamily = 'HindSiliguri';

  static ThemeData get lightTheme => _buildTheme(AppPalette.light, Brightness.light);

  static ThemeData get darkTheme => _buildTheme(AppPalette.dark, Brightness.dark);

  static ThemeData _buildTheme(AppPalette p, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primaryLight,
      onPrimaryContainer: p.primaryDark,
      secondary: p.accent,
      onSecondary: isDark ? const Color(0xFF2B1C06) : Colors.white,
      secondaryContainer: p.accentLight,
      onSecondaryContainer: p.accentText,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      outline: p.border,
      error: p.danger,
      onError: isDark ? const Color(0xFF2D0A09) : Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.surface,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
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
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: p.textPrimary,
        ),
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14.5,
          color: p.textSecondary,
          height: 1.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border, width: isDark ? 1 : 0),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surfaceElevated,
        modalBackgroundColor: p.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.textMuted.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: isDark ? p.primaryLight : p.primary,
        headerForegroundColor: isDark ? p.textPrimary : Colors.white,
        dividerColor: p.border,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: p.surfaceElevated,
        dialBackgroundColor: p.background,
        hourMinuteColor: p.primaryLight,
        hourMinuteTextColor: p.primaryDark,
        entryModeIconColor: p.primary,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: p.border),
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
            fontFamily: fontFamily,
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
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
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
              fontFamily: fontFamily,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? p.background : p.surface,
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
          fontFamily: fontFamily,
          color: p.textSecondary,
        ),
        hintStyle: TextStyle(
          fontFamily: fontFamily,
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
          fontFamily: fontFamily,
          fontSize: 13.5,
          color: p.textPrimary,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: p.primaryDark,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.primary;
          return isDark ? p.textMuted : null;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return p.primary.withValues(alpha: isDark ? 0.42 : 0.35);
          }
          return isDark ? p.border : null;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.primary;
          return null;
        }),
        checkColor: WidgetStateProperty.all(p.onPrimary),
        side: BorderSide(color: p.textMuted, width: 1.5),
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
              fontFamily: fontFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: p.primaryDark,
            );
          }
          return TextStyle(
            fontFamily: fontFamily,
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
      listTileTheme: ListTileThemeData(
        textColor: p.textPrimary,
        iconColor: p.textSecondary,
      ),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: p.textSecondary,
        collapsedIconColor: p.textSecondary,
      ),
      dividerTheme: DividerThemeData(
        color: p.border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.tooltipBg,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          color: p.tooltipText,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.primary,
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: p.textPrimary,
          height: 1.3,
        ),
        titleLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
          height: 1.3,
        ),
        titleMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
          height: 1.35,
        ),
        bodyLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 15,
          color: p.textPrimary,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          color: p.textSecondary,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12.5,
          color: p.textMuted,
          height: 1.4,
        ),
      ),
    );
  }
}
