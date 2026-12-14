import '../core/theme/app_colors_base.dart';
import '../data/models/work.dart';

/// Computed assignment status (rule from DATABASE_SCHEMA.md 2.4 and the
/// overview 9.1):
///  * completed   - is_completed
///  * overdue     - not completed and now > (extended ?? original)
///  * extended    - not completed, has an extension and still before it
///  * inProgress  - some checklist items are done
///  * notStarted  - nothing done
///
/// A completed assignment is never overdue just because the date passed.
AcademicStatus assignmentStatus(
  Assignment a,
  List<ChecklistItem> items,
  DateTime now,
) {
  if (a.isCompleted) return AcademicStatus.completed;
  final deadline = DateTime.fromMillisecondsSinceEpoch(a.effectiveDeadline);
  if (now.isAfter(deadline)) return AcademicStatus.overdue;
  if (a.extendedDeadline != null) return AcademicStatus.extended;
  if (items.any((i) => i.isDone)) return AcademicStatus.inProgress;
  return AcademicStatus.notStarted;
}

/// 0.0 .. 1.0 progress of an assignment from its checklist.
double assignmentProgress(Assignment a, List<ChecklistItem> items) {
  if (a.isCompleted) return 1;
  if (items.isEmpty) return 0;
  return items.where((i) => i.isDone).length / items.length;
}

AcademicStatus phaseStatus(
  ProjectPhase p,
  List<ProjectTask> tasks,
  DateTime now,
) {
  if (p.isCompleted) return AcademicStatus.completed;
  if (now.isAfter(DateTime.fromMillisecondsSinceEpoch(p.deadline))) {
    return AcademicStatus.overdue;
  }
  if (tasks.any((t) => t.isCompleted)) return AcademicStatus.inProgress;
  return AcademicStatus.notStarted;
}

double phaseProgress(ProjectPhase p, List<ProjectTask> tasks) {
  if (p.isCompleted) return 1;
  if (tasks.isEmpty) return 0;
  return tasks.where((t) => t.isCompleted).length / tasks.length;
}

/// Whole calendar days from [now] to [target] (negative when in the past).
int daysUntil(DateTime target, DateTime now) {
  final a = DateTime.utc(target.year, target.month, target.day);
  final b = DateTime.utc(now.year, now.month, now.day);
  return a.difference(b).inDays;
}
