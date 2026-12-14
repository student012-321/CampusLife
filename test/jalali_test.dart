import 'package:campuslife/core/utils/calendar_system.dart';
import 'package:campuslife/core/utils/jalali.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Nowruz dates', () {
    expect(toJalali(2026, 3, 21), const JalaliDate(1405, 1, 1));
    expect(toJalali(2025, 3, 21), const JalaliDate(1404, 1, 1));
    expect(toJalali(2024, 3, 20), const JalaliDate(1403, 1, 1));
  });

  test('Aban 1405', () {
    expect(toJalali(2026, 11, 10), const JalaliDate(1405, 8, 19));
    expect(toJalali(2026, 11, 9), const JalaliDate(1405, 8, 18));
    expect(jalaliToDateTime(1405, 8, 19), DateTime(2026, 11, 10));
  });

  test('round trip over many years', () {
    var d = DateTime(2000, 1, 1);
    for (var i = 0; i < 12000; i++) {
      final j = dateTimeToJalali(d);
      expect(jalaliToDateTime(j.year, j.month, j.day), d, reason: '$d');
      d = DateTime(d.year, d.month, d.day + 1);
    }
  });

  test('leap years and month lengths', () {
    expect(isJalaliLeapYear(1403), isTrue);
    expect(isJalaliLeapYear(1404), isFalse);
    expect(jalaliMonthLength(1403, 12), 30);
    expect(jalaliMonthLength(1404, 12), 29);
    expect(jalaliMonthLength(1405, 7), 30);
    expect(jalaliMonthLength(1405, 6), 31);
  });

  test('persian weekday numbering (1 = Saturday)', () {
    expect(persianWeekday(DateTime(2026, 11, 7)), 1); // Saturday
    expect(persianWeekday(DateTime(2026, 11, 9)), 3); // Monday
    expect(persianWeekday(DateTime(2026, 11, 13)), 7); // Friday
    for (var p = 1; p <= 7; p++) {
      final d = DateTime(2026, 11, 6 + p);
      expect(persianWeekday(d), p);
      expect(d.weekday, dartWeekdayOf(p));
    }
  });

  test('shiftMonth wraps years', () {
    const cal = JalaliCalendar();
    final p = cal.shiftMonth(1405, 12, 1);
    expect(p.year, 1406);
    expect(p.month, 1);
    final q = cal.shiftMonth(1405, 1, -1);
    expect(q.year, 1404);
    expect(q.month, 12);
  });
}
