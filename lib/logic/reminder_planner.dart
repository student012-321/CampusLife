import '../core/utils/calendar_system.dart';
import '../data/app_data.dart';

enum ReminderKind { classSession, assignment, projectPhase, exam, event }

/// A notification that should be scheduled on the device. Contains only data;
/// the text is composed (and translated) by the notification service.
class PlannedReminder {
  const PlannedReminder({
    required this.kind,
    required this.fireAt,
    required this.dueAt,
    required this.title,
    this.courseTitle,
    this.place,
  });

  final ReminderKind kind;
  final DateTime fireAt;
  final DateTime dueAt;
  final String title;
  final String? courseTitle;
  final String? place;

  int get leadMinutes => dueAt.difference(fireAt).inMinutes;
}

const int kClassReminderLeadMinutes = 15;
const int kClassLookAheadDays = 14;
const int kMaxScheduled = 120;

/// Computes every reminder that should exist right now. The service cancels
/// all old notifications and schedules this list again, which automatically
/// handles changed deadlines (updated) and completed items (dropped).
List<PlannedReminder> planReminders(AppData d, DateTime now) {
  if (!d.settings.notificationsEnabled) return const [];
  final lead = d.settings.defaultReminderMinutes;
  final out = <PlannedReminder>[];
  final courses = {for (final c in d.activeCourses) c.id: c.title};

  void add(ReminderKind kind, DateTime due, int leadMin, String title,
      {String? course, String? place}) {
    final fire = due.subtract(Duration(minutes: leadMin));
    if (!fire.isAfter(now)) return;
    out.add(PlannedReminder(
      kind: kind,
      fireAt: fire,
      dueAt: due,
      title: title,
      courseTitle: course,
      place: place,
    ));
  }

  void addWithDayBefore(ReminderKind kind, DateTime due, String title,
      {String? course, String? place}) {
    add(kind, due, lead, title, course: course, place: place);
    if (lead != 1440) {
      add(kind, due, 1440, title, course: course, place: place);
    }
  }

  for (final a in d.activeAssignments) {
    if (a.isCompleted) continue;
    addWithDayBefore(
      ReminderKind.assignment,
      DateTime.fromMillisecondsSinceEpoch(a.effectiveDeadline),
      a.title,
      course: courses[a.courseId],
    );
  }

  final projects = {for (final p in d.activeProjects) p.id: p};
  for (final ph in d.activePhases) {
    if (ph.isCompleted) continue;
    final project = projects[ph.projectId];
    addWithDayBefore(
      ReminderKind.projectPhase,
      DateTime.fromMillisecondsSinceEpoch(ph.deadline),
      ph.title,
      course: project == null ? null : courses[project.courseId],
    );
  }

  for (final e in d.activeExams) {
    addWithDayBefore(
      ReminderKind.exam,
      DateTime.fromMillisecondsSinceEpoch(e.examDate),
      e.title,
      course: courses[e.courseId],
      place: e.classroom,
    );
  }

  for (final e in d.events) {
    if (!e.hasReminder) continue;
    add(ReminderKind.event, DateTime.fromMillisecondsSinceEpoch(e.eventDate),
        lead, e.title,
        place: e.location);
  }

  if (d.settings.classReminders) {
    final today = dateOnly(now);
    for (final s in d.activeSessions) {
      final course = courses[s.courseId];
      if (course == null) continue;
      for (var i = 0; i < kClassLookAheadDays; i++) {
        final day = addDays(today, i);
        if (persianWeekday(day) != s.dayOfWeek) continue;
        final due = DateTime(day.year, day.month, day.day, 0, s.startMinutes);
        add(ReminderKind.classSession, due, kClassReminderLeadMinutes, course,
            course: course, place: s.classroom);
        if (!s.repeatWeekly) break;
      }
    }
  }

  out.sort((a, b) => a.fireAt.compareTo(b.fireAt));
  return out.length > kMaxScheduled ? out.sublist(0, kMaxScheduled) : out;
}
