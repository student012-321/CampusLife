import 'package:campuslife/core/theme/app_colors_base.dart';
import 'package:campuslife/core/utils/fmt.dart';
import 'package:campuslife/data/backup_codec.dart';
import 'package:campuslife/data/models/academic.dart';
import 'package:campuslife/data/models/work.dart';
import 'package:campuslife/data/seed_data.dart';
import 'package:campuslife/logic/agenda.dart';
import 'package:campuslife/logic/conflicts.dart';
import 'package:campuslife/logic/reminder_planner.dart';
import 'package:campuslife/logic/status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 9, 12, 2); // Monday

  Assignment mk({int? ext, bool done = false, int due = 0}) => Assignment(
        id: 1,
        courseId: 1,
        title: 't',
        originalDeadline: due == 0
            ? now.add(const Duration(days: 3)).millisecondsSinceEpoch
            : due,
        extendedDeadline: ext,
        isCompleted: done,
        createdAt: 0,
      );

  test('assignment status rules', () {
    const none = <ChecklistItem>[];
    expect(assignmentStatus(mk(), none, now), AcademicStatus.notStarted);
    expect(
        assignmentStatus(
            mk(),
            [
              const ChecklistItem(
                  id: 1, assignmentId: 1, title: 'x', isDone: true)
            ],
            now),
        AcademicStatus.inProgress);
    expect(
        assignmentStatus(
            mk(ext: now.add(const Duration(days: 5)).millisecondsSinceEpoch),
            none,
            now),
        AcademicStatus.extended);
    expect(
        assignmentStatus(mk(done: true), none, now), AcademicStatus.completed);
    final past = now.subtract(const Duration(days: 1)).millisecondsSinceEpoch;
    expect(assignmentStatus(mk(due: past), none, now), AcademicStatus.overdue);
    expect(assignmentStatus(mk(due: past, done: true), none, now),
        AcademicStatus.completed);
    // extension that has also passed -> overdue
    expect(assignmentStatus(mk(due: past, ext: past), none, now),
        AcademicStatus.overdue);
  });

  test('daysUntil counts calendar days', () {
    expect(
        daysUntil(DateTime(2026, 11, 10, 0, 1), DateTime(2026, 11, 9, 23, 59)),
        1);
    expect(
        daysUntil(DateTime(2026, 11, 9, 23, 59), DateTime(2026, 11, 9, 0, 1)),
        0);
    expect(daysUntil(DateTime(2026, 11, 8), DateTime(2026, 11, 9)), -1);
  });

  TimetableSession s(int id, int dow, String a, String b) => TimetableSession(
      id: id,
      courseId: 1,
      dayOfWeek: dow,
      startTime: a,
      endTime: b,
      classroom: 'r');

  test('conflict detection', () {
    expect(
        sessionsOverlap(s(1, 1, '08:00', '10:00'), s(2, 1, '09:00', '11:00')),
        isTrue);
    expect(
        sessionsOverlap(s(1, 1, '08:00', '10:00'), s(2, 1, '10:00', '12:00')),
        isFalse);
    expect(
        sessionsOverlap(s(1, 1, '08:00', '10:00'), s(2, 2, '08:00', '10:00')),
        isFalse);
    final ids = conflictingSessionIds([
      s(1, 1, '08:00', '10:00'),
      s(2, 1, '09:00', '11:00'),
      s(3, 1, '12:00', '13:00')
    ]);
    expect(ids.length, 2);
    expect(
        conflictsFor(s(9, 1, '09:30', '10:30'), [s(1, 1, '08:00', '10:00')])
            .length,
        1);
    expect(
        conflictsFor(s(1, 1, '08:00', '10:00'), [s(1, 1, '08:00', '10:00')])
            .length,
        0);
  });

  test('seed data is internally consistent', () {
    final d = buildSeedData(now);
    expect(d.activeCourses.length, 6);
    expect(d.activeCredits, 18);
    expect(d.semesters.where((x) => !x.isArchived).length, 1);
    expect(conflictingSessionIds(d.activeSessions).length, 0);
    final ids = <int>{};
    for (final x in [
      ...d.semesters.map((e) => e.id),
      ...d.courses.map((e) => e.id),
      ...d.sessions.map((e) => e.id),
      ...d.assignments.map((e) => e.id),
      ...d.checklist.map((e) => e.id),
      ...d.projects.map((e) => e.id),
      ...d.phases.map((e) => e.id),
      ...d.tasks.map((e) => e.id),
      ...d.exams.map((e) => e.id),
      ...d.events.map((e) => e.id),
    ]) {
      expect(ids.add(x), isTrue, reason: 'duplicate id $x');
    }
  });

  test('agenda has weekly classes, deadlines and exams', () {
    final d = buildSeedData(now);
    final week = buildAgenda(d, now, DateTime(2026, 11, 15), now);
    expect(week.where((i) => i.kind == AgendaKind.classSession).length,
        greaterThan(3));
    expect(week.where((i) => i.kind == AgendaKind.exam).length, greaterThan(0));
    final monday = buildAgenda(d, now, now, now)
        .where((i) => i.kind == AgendaKind.classSession)
        .toList();
    expect(monday.length, 2); // DS 08:00 and OS 13:30 on Monday
    expect(monday.first.at.hour, 8);
  });

  test('reminder plan skips completed + past, respects settings', () {
    final d = buildSeedData(now);
    final plan = planReminders(d, now);
    expect(plan, isNotEmpty);
    expect(plan.every((r) => r.fireAt.isAfter(now)), isTrue);
    for (var i = 1; i < plan.length; i++) {
      expect(!plan[i].fireAt.isBefore(plan[i - 1].fireAt), isTrue);
    }
    final off =
        d.copyWith(settings: d.settings.copyWith(notificationsEnabled: false));
    expect(planReminders(off, now), isEmpty);
    final noClass =
        d.copyWith(settings: d.settings.copyWith(classReminders: false));
    expect(
        planReminders(noClass, now)
            .where((r) => r.kind == ReminderKind.classSession)
            .length,
        0);
  });

  test('backup round trip keeps every row', () {
    final d = buildSeedData(now);
    final text = BackupCodec.encodeString(d, now: now);
    final back = BackupCodec.decode(text);
    expect(back.semesters.length, d.semesters.length);
    expect(back.courses.length, d.courses.length);
    expect(back.sessions.length, d.sessions.length);
    expect(back.assignments.length, d.assignments.length);
    expect(back.checklist.length, d.checklist.length);
    expect(back.extensions.length, d.extensions.length);
    expect(back.projects.length, d.projects.length);
    expect(back.phases.length, d.phases.length);
    expect(back.tasks.length, d.tasks.length);
    expect(back.exams.length, d.exams.length);
    expect(back.events.length, d.events.length);
    expect(back.profile.name, d.profile.name);
    expect(back.nextId, greaterThan(40));
  });

  test('import accepts the hand written schema example and rejects junk', () {
    const sample = '''
{"app":"CampusLife","semesters":[{"title":"Fall","startDate":1,"endDate":2,
"courses":[{"title":"DS","code":"CE1","instructor":"x","colorHex":"#2563EB",
"sessions":[{"dayOfWeek":1,"startTime":"08:00","endTime":"10:00","classroom":"1"}],
"assignments":[{"title":"A","originalDeadline":5,"checklist":[{"title":"q","isDone":true}]}]}]}]}
''';
    final d = BackupCodec.decode(sample);
    expect(d.courses.length, 1);
    expect(d.assignments.length, 1);
    expect(d.checklist.length, 1);
    expect(d.assignments.first.courseId, d.courses.first.id);
    expect(
        () => BackupCodec.decode('not json'), throwsA(isA<FormatException>()));
    expect(() => BackupCodec.decode('{"app":"Other"}'),
        throwsA(isA<FormatException>()));
  });

  test('Fmt: persian digits + dates', () {
    final f = Fmt('fa');
    expect(f.digits('12:30'), '۱۲:۳۰');
    expect(f.date(DateTime(2026, 11, 10)), '۱۹ آبان ۱۴۰۵');
    expect(f.fullDate(DateTime(2026, 11, 10)), 'سه\u200cشنبه ۱۹ آبان ۱۴۰۵');
    expect(Fmt.toAscii('۱۲٫۵'), '12.5');
    final e = Fmt('en');
    expect(e.date(DateTime(2026, 11, 9)), 'Nov 9, 2026');
    expect(e.fullDate(DateTime(2026, 11, 9)), 'Mon, Nov 9');
  });
}
