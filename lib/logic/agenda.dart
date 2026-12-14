import '../core/utils/calendar_system.dart';
import '../data/app_data.dart';
import '../data/models/academic.dart';

enum AgendaKind { classSession, assignment, projectPhase, exam, event }

/// One entry on the calendar / dashboard. It always points back to the record
/// it was created from ([refId]) so a tap can open the real details.
class AgendaItem {
  const AgendaItem({
    required this.kind,
    required this.at,
    this.end,
    required this.title,
    this.subtitle,
    this.courseId,
    required this.refId,
    this.isDone = false,
    this.eventCategory,
  });

  final AgendaKind kind;
  final DateTime at;
  final DateTime? end;
  final String title;
  final String? subtitle;
  final int? courseId;
  final int refId;
  final bool isDone;
  final String? eventCategory;
}

/// Builds all agenda items between [from] and [to] (both inclusive, whole
/// days) for the active semester.
List<AgendaItem> buildAgenda(
  AppData d,
  DateTime from,
  DateTime to,
  DateTime now,
) {
  final start = dateOnly(from);
  final endExclusive = addDays(dateOnly(to), 1);
  final items = <AgendaItem>[];

  bool inRange(DateTime t) => !t.isBefore(start) && t.isBefore(endExclusive);

  // Weekly classes.
  final courses = {for (final c in d.activeCourses) c.id: c};
  final today = dateOnly(now);
  for (final s in d.activeSessions) {
    final course = courses[s.courseId];
    if (course == null) continue;
    if (s.repeatWeekly) {
      for (var day = start; day.isBefore(endExclusive); day = addDays(day, 1)) {
        if (persianWeekday(day) == s.dayOfWeek) {
          items.add(_session(s, course.title, day));
        }
      }
    } else {
      // One-off session: only the next occurrence from today on.
      var day = today;
      while (persianWeekday(day) != s.dayOfWeek) {
        day = addDays(day, 1);
      }
      if (!day.isBefore(start) && day.isBefore(endExclusive)) {
        items.add(_session(s, course.title, day));
      }
    }
  }

  for (final a in d.activeAssignments) {
    final at = DateTime.fromMillisecondsSinceEpoch(a.effectiveDeadline);
    if (inRange(at)) {
      items.add(AgendaItem(
        kind: AgendaKind.assignment,
        at: at,
        title: a.title,
        subtitle: courses[a.courseId]?.title,
        courseId: a.courseId,
        refId: a.id,
        isDone: a.isCompleted,
      ));
    }
  }

  final projects = {for (final p in d.activeProjects) p.id: p};
  for (final ph in d.activePhases) {
    final at = DateTime.fromMillisecondsSinceEpoch(ph.deadline);
    if (inRange(at)) {
      final project = projects[ph.projectId];
      items.add(AgendaItem(
        kind: AgendaKind.projectPhase,
        at: at,
        title: ph.title,
        subtitle: project?.title,
        courseId: project?.courseId,
        refId: ph.id,
        isDone: ph.isCompleted,
      ));
    }
  }

  for (final e in d.activeExams) {
    final at = DateTime.fromMillisecondsSinceEpoch(e.examDate);
    if (inRange(at)) {
      items.add(AgendaItem(
        kind: AgendaKind.exam,
        at: at,
        title: e.title,
        subtitle: courses[e.courseId]?.title,
        courseId: e.courseId,
        refId: e.id,
      ));
    }
  }

  for (final e in d.events) {
    final at = DateTime.fromMillisecondsSinceEpoch(e.eventDate);
    if (inRange(at)) {
      items.add(AgendaItem(
        kind: AgendaKind.event,
        at: at,
        title: e.title,
        subtitle: e.location,
        refId: e.id,
        eventCategory: e.category.name,
      ));
    }
  }

  items.sort((a, b) => a.at.compareTo(b.at));
  return items;
}

AgendaItem _session(TimetableSession s, String courseTitle, DateTime day) {
  final at = DateTime(day.year, day.month, day.day, 0, s.startMinutes);
  final end = DateTime(day.year, day.month, day.day, 0, s.endMinutes);
  return AgendaItem(
    kind: AgendaKind.classSession,
    at: at,
    end: end,
    title: courseTitle,
    subtitle: s.classroom,
    courseId: s.courseId,
    refId: s.id,
  );
}
