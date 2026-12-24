class BnFormat {
  static const List<String> _bnDigits = [
    '০',
    '১',
    '২',
    '৩',
    '৪',
    '৫',
    '৬',
    '৭',
    '৮',
    '৯',
  ];

  static const List<String> _bnMonths = [
    'জানুয়ারি',
    'ফেব্রুয়ারি',
    'মার্চ',
    'এপ্রিল',
    'মে',
    'জুন',
    'জুলাই',
    'আগস্ট',
    'সেপ্টেম্বর',
    'অক্টোবর',
    'নভেম্বর',
    'ডিসেম্বর',
  ];

  static const List<String> _bnMonthsShort = [
    'জানু',
    'ফেব্রু',
    'মার্চ',
    'এপ্রি',
    'মে',
    'জুন',
    'জুলা',
    'আগ',
    'সেপ্টে',
    'অক্টো',
    'নভে',
    'ডিসে',
  ];

  static const List<String> _bnWeekdays = [
    'সোমবার',
    'মঙ্গলবার',
    'বুধবার',
    'বৃহস্পতিবার',
    'শুক্রবার',
    'শনিবার',
    'রবিবার',
  ];

  static const List<String> _bnWeekdaysShort = [
    'সোম',
    'মঙ্গল',
    'বুধ',
    'বৃহঃ',
    'শুক্র',
    'শনি',
    'রবি',
  ];

  static String digits(Object input) {
    final s = input.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final code = s.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        buffer.write(_bnDigits[code - 48]);
      } else {
        buffer.write(s[i]);
      }
    }
    return buffer.toString();
  }

  static String decimal(double value, {int decimals = 1}) {
    return digits(value.toStringAsFixed(decimals));
  }

  static String dateFull(DateTime date) {
    return '${digits(date.day)} ${_bnMonths[date.month - 1]} ${digits(date.year)}';
  }

  static String dateWithWeekday(DateTime date) {
    final weekday = _bnWeekdays[date.weekday - 1];
    return '$weekday, ${dateFull(date)}';
  }

  static String dateShort(DateTime date) {
    return '${digits(date.day)} ${_bnMonthsShort[date.month - 1]}';
  }

  static String dateIso(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  static DateTime parseIsoDate(String raw) {
    final parsed = DateTime.tryParse(raw);
    return parsed ?? DateTime.now();
  }

  static String weekdayShort(int weekday) {
    if (weekday < 1 || weekday > 7) return '';
    return _bnWeekdaysShort[weekday - 1];
  }

  static String time12(int hour, int minute) {
    String period;
    if (hour >= 4 && hour < 6) {
      period = 'ভোর';
    } else if (hour >= 6 && hour < 12) {
      period = 'সকাল';
    } else if (hour >= 12 && hour < 15) {
      period = 'দুপুর';
    } else if (hour >= 15 && hour < 18) {
      period = 'বিকেল';
    } else if (hour >= 18 && hour < 20) {
      period = 'সন্ধ্যা';
    } else {
      period = 'রাত';
    }
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final mm = minute.toString().padLeft(2, '0');
    return '$period ${digits(h12)}:${digits(mm)}';
  }

  static String severityLabel(double score) {
    if (score <= 0.5) return 'উপসর্গ নেই';
    if (score <= 3.5) return 'হালকা';
    if (score <= 6.5) return 'মাঝারি';
    return 'তীব্র';
  }

  static String daysSummary(List<int> daysOfWeek) {
    if (daysOfWeek.isEmpty || daysOfWeek.length == 7) {
      return 'প্রতিদিন';
    }
    final sorted = List<int>.from(daysOfWeek)..sort();
    return sorted.map(weekdayShort).join(', ');
  }

  static String relativeDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'আজ';
    if (diff == 1) return 'গতকাল';
    if (diff > 1 && diff < 7) return '${digits(diff)} দিন আগে';
    return dateFull(date);
  }
}
