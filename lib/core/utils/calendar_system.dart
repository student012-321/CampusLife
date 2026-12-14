import 'jalali.dart';

/// Year / month / day triple in the active calendar system.
class DateParts {
  const DateParts(this.year, this.month, this.day);
  final int year;
  final int month;
  final int day;
}

/// Index helper: the app numbers weekdays like the database schema does,
/// 1 = Saturday ... 7 = Friday (the Persian week).
int persianWeekday(DateTime d) => ((d.weekday + 1) % 7) + 1;

/// Dart weekday (Mon=1..Sun=7) of a persian weekday index (Sat=1..Fri=7).
int dartWeekdayOf(int persianDow) => ((persianDow + 4) % 7) + 1;

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime addDays(DateTime d, int n) =>
    DateTime(d.year, d.month, d.day + n, d.hour, d.minute);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Abstraction over the two calendars the app can show.
abstract class CalendarSystem {
  const CalendarSystem();

  bool get isJalali;
  DateParts partsOf(DateTime d);
  DateTime dateOf(int year, int month, int day, [int hour = 0, int minute = 0]);
  int daysInMonth(int year, int month);
  String monthName(int month);

  /// Month [delta] steps away from (year, month).
  DateParts shiftMonth(int year, int month, int delta) {
    final index = year * 12 + (month - 1) + delta;
    return DateParts(index ~/ 12, (index % 12) + 1, 1);
  }

  /// First day of the month containing [d].
  DateTime monthStart(DateTime d) {
    final p = partsOf(d);
    return dateOf(p.year, p.month, 1);
  }
}

class JalaliCalendar extends CalendarSystem {
  const JalaliCalendar();

  static const _months = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', //
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];

  @override
  bool get isJalali => true;

  @override
  DateParts partsOf(DateTime d) {
    final j = dateTimeToJalali(d);
    return DateParts(j.year, j.month, j.day);
  }

  @override
  DateTime dateOf(int year, int month, int day,
          [int hour = 0, int minute = 0]) =>
      jalaliToDateTime(year, month, day, hour, minute);

  @override
  int daysInMonth(int year, int month) => jalaliMonthLength(year, month);

  @override
  String monthName(int month) => _months[month - 1];
}

class GregorianCalendar extends CalendarSystem {
  const GregorianCalendar();

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', //
    'August', 'September', 'October', 'November', 'December',
  ];

  @override
  bool get isJalali => false;

  @override
  DateParts partsOf(DateTime d) => DateParts(d.year, d.month, d.day);

  @override
  DateTime dateOf(int year, int month, int day,
          [int hour = 0, int minute = 0]) =>
      DateTime(year, month, day, hour, minute);

  @override
  int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  @override
  String monthName(int month) => _months[month - 1];
}
