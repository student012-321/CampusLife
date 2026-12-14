import 'calendar_system.dart';

/// Locale aware formatting (digits, Jalali/Gregorian dates, times).
/// Pure Dart, no Flutter dependency.
class Fmt {
  Fmt(this.lang)
      : cal = lang == 'fa' ? const JalaliCalendar() : const GregorianCalendar();

  final String lang;
  final CalendarSystem cal;

  bool get isFa => lang == 'fa';

  static const _fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  static const _weekdaysFa = [
    'شنبه', 'یک\u200cشنبه', 'دوشنبه', 'سه\u200cشنبه', //
    'چهارشنبه', 'پنج\u200cشنبه', 'جمعه',
  ];
  static const _weekdaysEn = [
    'Saturday', 'Sunday', 'Monday', 'Tuesday', //
    'Wednesday', 'Thursday', 'Friday',
  ];
  static const _weekdaysShortFa = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
  static const _weekdaysShortEn = [
    'Sat',
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri'
  ];

  /// Converts every ASCII digit of [v] to the digits of the active language.
  String digits(Object v) {
    final s = v.toString();
    if (!isFa) return s;
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r >= 48 && r <= 57) {
        b.write(_fa[r - 48]);
      } else {
        b.write(String.fromCharCode(r));
      }
    }
    return b.toString();
  }

  /// Parses user typed digits (Persian / Arabic-Indic / Latin) into ASCII.
  static String toAscii(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r >= 0x06F0 && r <= 0x06F9) {
        b.write(r - 0x06F0);
      } else if (r >= 0x0660 && r <= 0x0669) {
        b.write(r - 0x0660);
      } else if (r == 0x066B || r == 0x060C) {
        b.write('.');
      } else {
        b.write(String.fromCharCode(r));
      }
    }
    return b.toString();
  }

  String number(num n, {int decimals = 0}) => digits(
      decimals == 0 ? n.round().toString() : n.toStringAsFixed(decimals));

  String weekdayName(int persianDow) =>
      (isFa ? _weekdaysFa : _weekdaysEn)[persianDow - 1];

  String weekdayShort(int persianDow) =>
      (isFa ? _weekdaysShortFa : _weekdaysShortEn)[persianDow - 1];

  String monthName(int month) => cal.monthName(month);

  String hm(String hmString) => digits(hmString);

  String time(DateTime d) => digits(
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}');

  String minutesOfDay(int minutes) => digits(
      '${((minutes ~/ 60) % 24).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}');

  String _enMonthShort(int m) => cal.monthName(m).substring(0, 3);

  /// "۱۹ آبان" / "Nov 9"
  String dayMonth(DateTime d) {
    final p = cal.partsOf(d);
    return isFa
        ? digits('${p.day} ${cal.monthName(p.month)}')
        : '${_enMonthShort(p.month)} ${p.day}';
  }

  /// "۱۹ آبان ۱۴۰۵" / "Nov 9, 2026"
  String date(DateTime d) {
    final p = cal.partsOf(d);
    return isFa
        ? digits('${p.day} ${cal.monthName(p.month)} ${p.year}')
        : '${_enMonthShort(p.month)} ${p.day}, ${p.year}';
  }

  /// "دوشنبه ۱۹ آبان ۱۴۰۵" / "Mon, Nov 9"
  String fullDate(DateTime d) {
    final w = persianWeekday(d);
    final p = cal.partsOf(d);
    return isFa
        ? digits(
            '${weekdayName(w)} ${p.day} ${cal.monthName(p.month)} ${p.year}')
        : '${weekdayShort(w)}, ${_enMonthShort(p.month)} ${p.day}';
  }

  /// "دوشنبه ۱۹ آبان" / "Mon, Nov 9"
  String weekdayDayMonth(DateTime d) {
    final w = persianWeekday(d);
    final p = cal.partsOf(d);
    return isFa
        ? digits('${weekdayName(w)} ${p.day} ${cal.monthName(p.month)}')
        : '${weekdayShort(w)}, ${_enMonthShort(p.month)} ${p.day}';
  }

  /// "آبان ۱۴۰۵" / "November 2026"
  String monthYear(int year, int month) =>
      digits('${cal.monthName(month)} $year');

  /// "۲۵ آبان ۲۳:۵۹" / "Nov 25, 23:59"
  String dateTime(DateTime d) =>
      isFa ? '${dayMonth(d)} ${time(d)}' : '${dayMonth(d)}, ${time(d)}';

  /// "دوشنبه ۲۵ آبان ۱۴۰۵ • ساعت ۲۳:۵۹"
  String fullDateTime(DateTime d, String atWord) =>
      '${fullDate(d)} • $atWord ${time(d)}';

  /// Minutes -> "15 minutes" / "1 hour" / "2 days" (localised by caller words).
  String durationLabel(int minutes,
      {required String min, required String hour, required String day}) {
    if (minutes % 1440 == 0 && minutes >= 1440) {
      return '${digits(minutes ~/ 1440)} $day';
    }
    if (minutes % 60 == 0 && minutes >= 60) {
      return '${digits(minutes ~/ 60)} $hour';
    }
    return '${digits(minutes)} $min';
  }
}
