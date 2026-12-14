import '../core/utils/calendar_system.dart';
import '../core/utils/fmt.dart';

/// Suggested name of the semester that contains [now].
/// Persian: first term = Mehr..Dey, second term = Bahman..Khordad,
/// summer = Tir..Shahrivar.  English: Fall / Spring / Summer.
String defaultSemesterTitle(DateTime now, String lang) {
  final f = Fmt(lang);
  if (lang == 'fa') {
    final p = const JalaliCalendar().partsOf(now);
    final m = p.month;
    if (m >= 7 && m <= 10) {
      return 'نیم‌سال اول ${f.digits(p.year)}-${f.digits(p.year + 1)}';
    }
    if (m >= 11) {
      return 'نیم‌سال دوم ${f.digits(p.year)}-${f.digits(p.year + 1)}';
    }
    if (m <= 3) {
      return 'نیم‌سال دوم ${f.digits(p.year - 1)}-${f.digits(p.year)}';
    }
    return 'نیم‌سال تابستان ${f.digits(p.year)}';
  }
  final m = now.month;
  if (m >= 9) return 'Fall ${now.year}';
  if (m >= 6) return 'Summer ${now.year}';
  if (m >= 2) return 'Spring ${now.year}';
  return 'Fall ${now.year - 1}';
}

/// Default start/end of a new semester that begins at [now].
(DateTime, DateTime) defaultSemesterRange(DateTime now) {
  final start = dateOnly(now);
  return (start, addDays(start, 120));
}
