import 'package:flutter/widgets.dart';

import '../services/settings_service.dart';
import 'bengali_format.dart';

/// Lightweight bilingual helper for Bangla (`bn`) and English (`en`).
///
/// Rebuilds automatically whenever `SettingsService.instance.languageNotifier`
/// changes because `MaterialApp.locale` listens to it.
extension AppLanguageContext on BuildContext {
  String get langCode => Localizations.localeOf(this).languageCode == 'en'
      ? 'en'
      : 'bn';

  bool get isEnglish => langCode == 'en';

  String tr(String bn, String en) => isEnglish ? en : bn;
}

/// Locale-aware formatting & canonical category/option label helpers.
///
/// Stored DB / Firestore values remain canonical Bengali strings so existing
/// SQLite records, personal notes, Google Drive backups, and Firestore queries
/// stay 100% backward-compatible.
class AppText {
  AppText._();

  static bool get isEnglishNow => SettingsService.instance.isEnglish;

  static const List<String> _enMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _enMonthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _enWeekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _enWeekdaysShort = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const Map<String, String> _categoryEnMap = {
    'সব': 'All',
    'ত্বকের যত্ন': 'Skin Care',
    'খাবার/ট্রিগার': 'Food / Triggers',
    'ঘুম ও চাপ': 'Sleep & Stress',
    'ডাক্তারের পরামর্শ': 'Doctor Advice',
    'অন্যান্য': 'Other',
  };

  static const Map<String, String> _triggerCategoryEnMap = {
    'সব': 'All',
    'মানসিক চাপ': 'Stress',
    'খাদ্যাভ্যাস': 'Diet',
    'আবহাওয়া ও পরিবেশ': 'Weather & Env',
    'ত্বকের যত্ন ও আঘাত': 'Skin Care & Injury',
    'স্বাস্থ্য ও ওষুধ': 'Health & Meds',
  };

  static const Map<String, String> _medTypeEnMap = {
    'মলম / ক্রিম': 'Ointment / Cream',
    'ট্যাবলেট / ক্যাপসুল': 'Tablet / Capsule',
    'শ্যাম্পু / লোশন': 'Shampoo / Lotion',
    'ময়েশ্চারাইজার': 'Moisturizer',
    'ইনজেকশন / বায়োলজিক': 'Injection / Biologic',
    'ফটোথেরাপি': 'Phototherapy',
    'অন্যান্য': 'Other',
  };

  static const Map<String, String> _bodyAreaEnMap = {
    'সব': 'All',
    'মাথার ত্বক': 'Scalp',
    'কনুই': 'Elbow',
    'হাঁটু': 'Knee',
    'হাত ও আঙুল': 'Hands & Fingers',
    'পা ও গোড়ালি': 'Feet & Ankles',
    'নখ': 'Nails',
    'পিঠ': 'Back',
    'বুক ও পেট': 'Chest & Abdomen',
    'মুখমণ্ডল': 'Face',
    'ভাঁজযুক্ত স্থান': 'Skin Folds',
    'সম্পূর্ণ শরীর': 'Full Body',
  };

  static String categoryLabel(String canonical, {required bool isEnglish}) {
    if (!isEnglish) return canonical;
    return _categoryEnMap[canonical] ?? canonical;
  }

  static String triggerCategoryLabel(
    String canonical, {
    required bool isEnglish,
  }) {
    if (!isEnglish) return canonical;
    return _triggerCategoryEnMap[canonical] ?? canonical;
  }

  static String medTypeLabel(String canonical, {required bool isEnglish}) {
    if (!isEnglish) return canonical;
    return _medTypeEnMap[canonical] ?? canonical;
  }

  static String bodyAreaLabel(String canonical, {required bool isEnglish}) {
    if (!isEnglish) return canonical;
    return _bodyAreaEnMap[canonical] ?? canonical;
  }

  static String digits(Object input, {required bool isEnglish}) =>
      isEnglish ? input.toString() : BnFormat.digits(input);

  static String decimal(
    double value, {
    int decimals = 1,
    required bool isEnglish,
  }) =>
      isEnglish
          ? value.toStringAsFixed(decimals)
          : BnFormat.decimal(value, decimals: decimals);

  static String dateFull(DateTime date, {required bool isEnglish}) {
    if (!isEnglish) return BnFormat.dateFull(date);
    return '${date.day} ${_enMonths[date.month - 1]} ${date.year}';
  }

  static String dateShort(DateTime date, {required bool isEnglish}) {
    if (!isEnglish) return BnFormat.dateShort(date);
    return '${date.day} ${_enMonthsShort[date.month - 1]}';
  }

  static String dateWithWeekday(DateTime date, {required bool isEnglish}) {
    if (!isEnglish) return BnFormat.dateWithWeekday(date);
    return '${_enWeekdays[date.weekday - 1]}, ${dateFull(date, isEnglish: true)}';
  }

  static String weekdayShort(int weekday, {required bool isEnglish}) {
    if (!isEnglish) return BnFormat.weekdayShort(weekday);
    if (weekday < 1 || weekday > 7) return '';
    return _enWeekdaysShort[weekday - 1];
  }

  static String time12(int hour, int minute, {required bool isEnglish}) {
    if (!isEnglish) return BnFormat.time12(hour, minute);
    final suffix = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final mm = minute.toString().padLeft(2, '0');
    return '$h12:$mm $suffix';
  }

  static String relativeDate(DateTime date, {required bool isEnglish}) {
    if (!isEnglish) return BnFormat.relativeDate(date);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff > 1 && diff < 7) return '$diff days ago';
    return dateFull(date, isEnglish: true);
  }

  static String severityLabel(double score, {required bool isEnglish}) {
    if (!isEnglish) return BnFormat.severityLabel(score);
    if (score <= 0.5) return 'None';
    if (score <= 3.5) return 'Mild';
    if (score <= 6.5) return 'Moderate';
    return 'Severe';
  }

  static String daysSummary(
    List<int> daysOfWeek, {
    required bool isEnglish,
  }) {
    if (!isEnglish) return BnFormat.daysSummary(daysOfWeek);
    if (daysOfWeek.isEmpty || daysOfWeek.length == 7) {
      return 'Daily';
    }
    final sorted = List<int>.from(daysOfWeek)..sort();
    return sorted.map((d) => weekdayShort(d, isEnglish: true)).join(', ');
  }

  static String tipsDisclaimer({required bool isEnglish}) => isEnglish
      ? 'Daily auto tips, admin extra tips, and personal notes are for general information and experience sharing only — not a substitute for medical advice or diagnosis. Consult a dermatologist before changing any medication.'
      : 'স্বয়ংক্রিয় দৈনিক টিপস, অ্যাডমিনের বাড়তি টিপস ও ব্যক্তিগত নোটগুলো সাধারণ তথ্য ও অভিজ্ঞতা বিনিময়ের জন্য—চিকিৎসকের পরামর্শ বা রোগ নির্ণয়ের বিকল্প নয়। ওষুধ পরিবর্তনের আগে ডার্মাটোলজিস্টের সাথে কথা বলুন।';

  static String generalDisclaimer({required bool isEnglish}) => isEnglish
      ? 'Information in this app is not a substitute for professional medical advice. Consult a dermatologist before changing any medication.'
      : 'এই অ্যাপের তথ্য চিকিৎসকের পরামর্শের বিকল্প নয়। ওষুধ পরিবর্তনের আগে ডার্মাটোলজিস্টের সাথে কথা বলুন।';

  static String appName({required bool isEnglish}) =>
      isEnglish ? 'Psoriasis Care' : 'সোরিয়াসিস সহায়িকা';

  static String appVersion({required bool isEnglish}) =>
      isEnglish ? '1.0.0' : '১.০.০';

  static String languageName(String code) =>
      code == 'en' ? 'English' : 'বাংলা';

  static const List<String> disclaimerPointsEn = [
    'This app ("Psoriasis Care") is designed solely for personal record-keeping, symptom tracking, and health awareness.',
    'No content, score, chart, or care guide in this app replaces professional medical diagnosis, treatment, or prescription.',
    'Always consult a registered dermatologist or physician before starting, changing, or stopping any medication.',
    'For urgent or severe symptoms (such as fever, sudden widespread redness, pus, or severe joint pain), seek immediate medical care.',
    'All your records, photos, and prescriptions stay offline on your device by default. You can optionally sign in with your own Gmail to back up and restore privately in your Google Drive (appDataFolder); this app has no custom backend server for your health records.',
  ];
}
