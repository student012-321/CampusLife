import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/calendar_system.dart';
import '../../data/app_data.dart';
import '../../data/models/exam_event.dart';
import '../../data/models/work.dart';
import '../../logic/conflicts.dart';
import '../../logic/reminder_planner.dart';
import '../../logic/status.dart';
import '../../providers/app_providers.dart';
import '../sheets/course_sheets.dart';
import '../sheets/exam_event_sheets.dart';
import '../sheets/work_sheets.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import 'assignment_detail_screen.dart';
import 'course_details_screen.dart';
import 'events_screen.dart';
import 'home_shell.dart';
import 'notifications_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final now = ref.watch(clockProvider);
    final p = context.pal;
    final f = context.fmt;
    final semester = data.activeSemester;

    final fullName = data.profile.name.trim();
    final hello = fullName.isEmpty
        ? context.tr('hello_plain')
        : context.tr('hello_name', {'name': fullName});

    final today = persianWeekday(now);
    final courses = {for (final c in data.activeCourses) c.id: c};
    final todaySessions = data.activeSessions
        .where((s) => s.dayOfWeek == today)
        .toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    final conflicts = conflictingSessionIds(data.activeSessions);
    final nowMinutes = now.hour * 60 + now.minute;

    final pendingAssignments =
        data.activeAssignments.where((a) => !a.isCompleted).toList();

    // Upcoming (and overdue) deadlines, nearest first.
    final deadlines = _deadlines(data, now);
    final upcomingEvents = data.events.where((e) {
      final t = DateTime.fromMillisecondsSinceEpoch(e.eventDate);
      return t.isAfter(now) && t.isBefore(addDays(now, 8));
    }).toList()
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));

    final hasAlerts =
        planReminders(data, now).any((r) => r.fireAt.isBefore(addDays(now, 1)));

    return Column(
      children: [
        // ------------------------------------------------------------ header
        Container(
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(bottom: BorderSide(color: p.outlineVariant)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hello,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.of(16, w: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(
                          '${f.fullDate(now)}${semester == null ? '' : ' • ${semester.title}'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.of(11)
                              .copyWith(color: p.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconSquare(
                    icon: Icons.notifications_none_rounded,
                    circle: true,
                    size: 40,
                    badge: hasAlerts,
                    tooltip: context.tr('notifications'),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const NotificationsScreen())),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // -------------------------------------------------------- KPIs
              Row(
                children: [
                  _Kpi(
                    label: context.tr('kpi_active_assignments'),
                    value: context.tr('n_assignments',
                        {'n': f.digits(pendingAssignments.length)}),
                    color: p.tertiary,
                  ),
                  const SizedBox(width: 8),
                  _Kpi(
                    label: context.tr('kpi_units'),
                    value: context
                        .tr('n_units', {'n': f.digits(data.activeCredits)}),
                    color: p.secondary,
                  ),
                  const SizedBox(width: 8),
                  _Kpi(
                    label: context.tr('kpi_gpa'),
                    value: data.profile.gpa == null
                        ? '—'
                        : f.number(data.profile.gpa!, decimals: 2),
                    color: p.primary,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (data.activeCourses.isEmpty)
                AppCard(
                  child: EmptyState(
                    icon: Icons.menu_book_outlined,
                    title: context.tr('empty_courses_title'),
                    message: context.tr('empty_courses_msg'),
                    actionLabel: context.tr('get_started'),
                    onAction: () => showCourseSheet(context),
                  ),
                )
              else ...[
                // ----------------------------------------------- today classes
                SectionHeader(
                  title: context.tr(
                      'today_classes', {'n': f.digits(todaySessions.length)}),
                  actionLabel: context.tr('view_schedule'),
                  onAction: () => ref.read(tabIndexProvider.notifier).select(1),
                ),
                const SizedBox(height: 10),
                if (todaySessions.isEmpty)
                  AppCard(
                    child: EmptyState(
                      compact: true,
                      icon: Icons.free_breakfast_outlined,
                      title: context.tr('no_class_today'),
                      message: context.tr('no_class_today_msg'),
                    ),
                  )
                else
                  for (final s in todaySessions) ...[
                    if (courses[s.courseId] != null)
                      ClassCard(
                        session: s,
                        course: courses[s.courseId]!,
                        isNow: nowMinutes >= s.startMinutes &&
                            nowMinutes < s.endMinutes,
                        hasConflict: conflicts.contains(s.id),
                        onTap: () => openCourse(context, s.courseId),
                      ),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 4),

                // ------------------------------------------------- deadlines
                SectionHeader(
                  title: context.tr('deadlines_title'),
                  actionLabel: context.tr('all_assignments'),
                  onAction: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AllAssignmentsScreen())),
                ),
                const SizedBox(height: 10),
                if (deadlines.isEmpty)
                  AppCard(
                    child: EmptyState(
                      compact: true,
                      icon: Icons.task_alt,
                      title: context.tr('no_deadlines'),
                      message: context.tr('no_deadlines_msg'),
                      actionLabel: context.tr('add_assignment'),
                      onAction: () => showAssignmentSheet(context),
                    ),
                  )
                else
                  for (final d in deadlines) ...[
                    _buildDeadline(context, data, d, now),
                    const SizedBox(height: 10),
                  ],

                // --------------------------------------------------- events
                if (upcomingEvents.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  SectionHeader(
                    title: context.tr('upcoming_events'),
                    actionLabel: context.tr('all_events'),
                    onAction: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const EventsScreen())),
                  ),
                  const SizedBox(height: 10),
                  for (final e in upcomingEvents.take(3)) ...[
                    EventTile(
                        event: e,
                        onTap: () => showEventSheet(context, existing: e)),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
              // Quick add shortcuts (required by the product overview).
              const SizedBox(height: 8),
              _QuickActions(hasCourses: data.activeCourses.isNotEmpty),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDeadline(
      BuildContext context, AppData data, _Deadline d, DateTime now) {
    if (d.exam != null) {
      final e = d.exam!;
      return ExamAlertCard(
        exam: e,
        course: data.courseById(e.courseId),
        now: now,
        onTap: () => openCourse(context, e.courseId, tab: CourseTab.exams),
      );
    }
    if (d.assignment != null) {
      final a = d.assignment!;
      final items = data.checklistOf(a.id);
      final course = data.courseById(a.courseId);
      final f = context.fmt;
      final done = items.where((i) => i.isDone).length;
      return DeadlineCard(
        title: a.title,
        courseTitle: course?.title,
        due: DateTime.fromMillisecondsSinceEpoch(a.effectiveDeadline),
        now: now,
        status: assignmentStatus(a, items, now),
        progress: assignmentProgress(a, items),
        progressLabel: items.isEmpty
            ? null
            : context.tr(
                'x_of_y', {'x': f.digits(done), 'y': f.digits(items.length)}),
        onTap: () =>
            openCourse(context, a.courseId, tab: CourseTab.assignments),
      );
    }
    final ph = d.phase!;
    final tasks = data.tasksOf(ph.id);
    final project = data.activeProjects.firstWhere((p) => p.id == ph.projectId);
    final course = data.courseById(project.courseId);
    return DeadlineCard(
      title: '${project.title} — ${ph.title}',
      courseTitle: course?.title,
      due: DateTime.fromMillisecondsSinceEpoch(ph.deadline),
      now: now,
      status: phaseStatus(ph, tasks, now),
      progress: phaseProgress(ph, tasks),
      onTap: () =>
          openCourse(context, project.courseId, tab: CourseTab.projects),
    );
  }

  List<_Deadline> _deadlines(AppData data, DateTime now) {
    final horizon = addDays(now, 15);
    final out = <_Deadline>[];
    for (final a in data.activeAssignments) {
      if (a.isCompleted) continue;
      final t = DateTime.fromMillisecondsSinceEpoch(a.effectiveDeadline);
      if (t.isBefore(horizon)) out.add(_Deadline(t, assignment: a));
    }
    for (final ph in data.activePhases) {
      if (ph.isCompleted) continue;
      final t = DateTime.fromMillisecondsSinceEpoch(ph.deadline);
      if (t.isBefore(horizon)) out.add(_Deadline(t, phase: ph));
    }
    for (final e in data.activeExams) {
      final t = DateTime.fromMillisecondsSinceEpoch(e.examDate);
      if (t.isAfter(now) && t.isBefore(horizon)) out.add(_Deadline(t, exam: e));
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out.take(6).toList();
  }
}

/// Opened from "all assignments" on the dashboard.
class AllAssignmentsScreen extends ConsumerWidget {
  const AllAssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final now = ref.watch(clockProvider);
    final f = context.fmt;
    final list = [...data.activeAssignments]..sort((a, b) {
        if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
        return a.effectiveDeadline.compareTo(b.effectiveDeadline);
      });
    return Scaffold(
      appBar: PageAppBar(title: context.tr('all_assignments')),
      body: list.isEmpty
          ? EmptyState(
              icon: Icons.assignment_outlined,
              title: context.tr('empty_assignments_title'),
              message: context.tr('empty_assignments_msg'),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final a = list[i];
                final items = data.checklistOf(a.id);
                final done = items.where((c) => c.isDone).length;
                return DeadlineCard(
                  title: a.title,
                  courseTitle: data.courseById(a.courseId)?.title,
                  due: DateTime.fromMillisecondsSinceEpoch(a.effectiveDeadline),
                  now: now,
                  status: assignmentStatus(a, items, now),
                  progress: assignmentProgress(a, items),
                  progressLabel: items.isEmpty
                      ? null
                      : context.tr('x_of_y',
                          {'x': f.digits(done), 'y': f.digits(items.length)}),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            AssignmentDetailScreen(assignmentId: a.id)),
                  ),
                );
              },
            ),
    );
  }
}

class _Deadline {
  _Deadline(this.at, {this.assignment, this.phase, this.exam});
  final DateTime at;
  final Assignment? assignment;
  final ProjectPhase? phase;
  final Exam? exam;
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Expanded(
      child: AppCard(
        radius: AppRadius.md,
        padding: const EdgeInsets.all(10),
        child: SizedBox(
          height: 58,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.of(11, w: FontWeight.w700)
                      .copyWith(color: p.onSurfaceVariant)),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(value,
                    style: AppText.of(15, w: FontWeight.w700)
                        .copyWith(color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shortcuts for quick data entry (overview 4: "میانبرهای ثبت سریع").
class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.hasCourses});
  final bool hasCourses;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget chip(IconData icon, String label, VoidCallback onTap, Color color) =>
        Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: p.container,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: p.outlineVariant),
              ),
              child: Column(
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(height: 4),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.of(10, w: FontWeight.w700)),
                ],
              ),
            ),
          ),
        );

    void needCourse(VoidCallback action) {
      if (hasCourses) {
        action();
      } else {
        showSnack(context, context.tr('add_course_first'));
        showCourseSheet(context);
      }
    }

    return Row(
      children: [
        chip(Icons.assignment_add, context.tr('quick_assignment'),
            () => needCourse(() => showAssignmentSheet(context)), p.primary),
        const SizedBox(width: 8),
        chip(Icons.quiz_outlined, context.tr('quick_exam'),
            () => needCourse(() => showExamSheet(context)), p.tertiary),
        const SizedBox(width: 8),
        chip(Icons.event_available_outlined, context.tr('quick_event'),
            () => showEventSheet(context), p.secondary),
        const SizedBox(width: 8),
        chip(Icons.menu_book_outlined, context.tr('quick_course'),
            () => showCourseSheet(context), p.warning),
      ],
    );
  }
}
