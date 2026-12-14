import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/app_data.dart';
import '../../data/models/academic.dart';
import '../../data/models/exam_event.dart';
import '../../data/models/work.dart';
import '../../logic/conflicts.dart';
import '../../logic/status.dart';
import '../../providers/app_providers.dart';
import '../sheets/course_sheets.dart';
import '../sheets/exam_event_sheets.dart';
import '../sheets/work_sheets.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import 'assignment_detail_screen.dart';

enum CourseTab { overview, assignments, projects, exams }

void openCourse(BuildContext context, int courseId,
    {CourseTab tab = CourseTab.overview}) {
  Navigator.push(
    context,
    MaterialPageRoute(
        builder: (_) =>
            CourseDetailsScreen(courseId: courseId, initialTab: tab)),
  );
}

class CourseDetailsScreen extends ConsumerWidget {
  const CourseDetailsScreen(
      {super.key,
      required this.courseId,
      this.initialTab = CourseTab.overview});
  final int courseId;
  final CourseTab initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final course = data.courseById(courseId);
    if (course == null) {
      // The course was deleted while this page was open.
      return Scaffold(
        appBar: PageAppBar(title: context.tr('course')),
        body:
            EmptyState(icon: Icons.search_off, title: context.tr('not_found')),
      );
    }
    final p = context.pal;

    return DefaultTabController(
      length: 4,
      initialIndex: initialTab.index,
      child: Scaffold(
        appBar: PageAppBar(
          title: course.title,
          subtitle: [course.code, course.instructor]
              .where((e) => e.isNotEmpty)
              .join(' • '),
          actions: [
            IconSquare(
              icon: Icons.edit_outlined,
              tooltip: context.tr('edit'),
              onTap: () => showCourseSheet(context, existing: course),
            ),
            const SizedBox(width: 8),
            IconSquare(
              icon: Icons.delete_outline,
              color: p.error,
              tooltip: context.tr('delete'),
              onTap: () async {
                final ok = await confirmDialog(
                  context,
                  title: context.tr('delete_course'),
                  message: context.tr('delete_course_msg'),
                  confirmLabel: context.tr('delete'),
                  destructive: true,
                );
                if (ok && context.mounted) {
                  ref.read(appDataProvider.notifier).deleteCourse(course.id);
                  Navigator.pop(context);
                }
              },
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.containerLow,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: p.outlineVariant),
              ),
              child: TabBar(
                labelColor: p.primary,
                unselectedLabelColor: p.onSurfaceVariant,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: p.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                dividerColor: Colors.transparent,
                labelPadding: EdgeInsets.zero,
                labelStyle: AppText.of(11, w: FontWeight.w700),
                unselectedLabelStyle: AppText.of(11, w: FontWeight.w500),
                tabs: [
                  Tab(text: context.tr('tab_overview')),
                  Tab(text: context.tr('tab_assignments')),
                  Tab(text: context.tr('tab_projects')),
                  Tab(text: context.tr('tab_exams')),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _OverviewTab(course: course),
                  _AssignmentsTab(course: course),
                  _ProjectsTab(course: course),
                  _ExamsTab(course: course),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- overview --

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final f = context.fmt;
    final color = context.courseColor(course.colorHex);
    final sessions = data.sessions
        .where((s) => s.courseId == course.id)
        .toList()
      ..sort((a, b) {
        final order = ((a.dayOfWeek - context.weekStart + 7) % 7)
            .compareTo((b.dayOfWeek - context.weekStart + 7) % 7);
        return order != 0 ? order : a.startMinutes.compareTo(b.startMinutes);
      });
    final conflicts = conflictingSessionIds(data.activeSessions);
    final p = context.pal;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          child: Column(
            children: [
              InfoRow(
                  icon: Icons.person_outline,
                  label: context.tr('instructor'),
                  value: course.instructor.isEmpty ? '—' : course.instructor),
              InfoRow(
                  icon: Icons.tag,
                  label: context.tr('course_code'),
                  value: course.code.isEmpty ? '—' : f.digits(course.code)),
              InfoRow(
                  icon: Icons.scale_outlined,
                  label: context.tr('credits'),
                  value:
                      context.tr('n_units', {'n': f.digits(course.credits)})),
              InfoRow(
                  icon: Icons.meeting_room_outlined,
                  label: context.tr('default_room'),
                  value: (course.defaultRoom ?? '').isEmpty
                      ? '—'
                      : course.defaultRoom!),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionHeader(
          title: context.tr('weekly_sessions'),
          actionLabel: context.tr('add_session'),
          onAction: () => showSessionSheet(context, courseId: course.id),
        ),
        const SizedBox(height: 10),
        if (sessions.isEmpty)
          AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.schedule,
              title: context.tr('no_sessions'),
              actionLabel: context.tr('add_session'),
              onAction: () => showSessionSheet(context, courseId: course.id),
            ),
          )
        else
          for (final s in sessions) ...[
            AppCard(
              onTap: () => showSessionSheet(context, existing: s),
              child: Row(
                children: [
                  IconBox(icon: Icons.schedule, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${f.weekdayName(s.dayOfWeek)} • ${f.hm(s.startTime)}–${f.hm(s.endTime)}',
                          style: AppText.of(13, w: FontWeight.w700),
                        ),
                        Text(
                          '${context.tr('class_word')} ${s.classroom}${(s.topic ?? '').isEmpty ? '' : ' • ${s.topic}'}',
                          style: AppText.of(11)
                              .copyWith(color: p.onSurfaceVariant),
                        ),
                        if (conflicts.contains(s.id))
                          Text(context.tr('time_conflict'),
                              style: AppText.of(10, w: FontWeight.w700)
                                  .copyWith(color: p.warning)),
                      ],
                    ),
                  ),
                  Icon(Icons.edit_outlined,
                      size: 18, color: p.onSurfaceVariant),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

// -------------------------------------------------------------- assignments --

class _AssignmentsTab extends ConsumerWidget {
  const _AssignmentsTab({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final now = ref.watch(clockProvider);
    final list = data.assignments.where((a) => a.courseId == course.id).toList()
      ..sort((a, b) {
        if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
        return a.effectiveDeadline.compareTo(b.effectiveDeadline);
      });

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_assignment_${course.id}',
        onPressed: () => showAssignmentSheet(context, courseId: course.id),
        icon: const Icon(Icons.add),
        label: Text(context.tr('add_assignment')),
      ),
      body: list.isEmpty
          ? EmptyState(
              icon: Icons.assignment_outlined,
              title: context.tr('empty_assignments_title'),
              message: context.tr('empty_assignments_msg'),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final a = list[i];
                final items = data.checklistOf(a.id);
                final done = items.where((c) => c.isDone).length;
                return _AssignmentCard(
                  assignment: a,
                  items: items,
                  done: done,
                  now: now,
                );
              },
            ),
    );
  }
}

/// Assignment card of the course page (design "SCR_03_CourseDetails").
class _AssignmentCard extends ConsumerWidget {
  const _AssignmentCard({
    required this.assignment,
    required this.items,
    required this.done,
    required this.now,
  });

  final Assignment assignment;
  final List<ChecklistItem> items;
  final int done;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = assignment;
    final p = context.pal;
    final f = context.fmt;
    final status = assignmentStatus(a, items, now);
    final original = DateTime.fromMillisecondsSinceEpoch(a.originalDeadline);
    final due = DateTime.fromMillisecondsSinceEpoch(a.effectiveDeadline);
    return AppCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => AssignmentDetailScreen(assignmentId: a.id)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a.title, style: AppText.of(13, w: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(context.tr('official_short', {'date': f.dayMonth(original)}),
                  style: AppText.of(11).copyWith(color: p.onSurfaceVariant)),
              if (a.extendedDeadline != null)
                DueBadge(
                    text:
                        context.tr('extended_until', {'date': f.dayMonth(due)}),
                    color: p.warning),
              StatusBadge(status: status),
            ],
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
                context.tr('checklist_count',
                    {'x': f.digits(done), 'y': f.digits(items.length)}),
                style: AppText.of(11, w: FontWeight.w700)),
            for (final item in items)
              InkWell(
                onTap: () => ref
                    .read(appDataProvider.notifier)
                    .toggleChecklistItem(item.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Icon(
                          item.isDone
                              ? Icons.check_circle_outline
                              : Icons.radio_button_unchecked,
                          size: 18,
                          color: item.isDone ? p.success : p.onSurfaceVariant),
                      const SizedBox(width: 8),
                      Expanded(child: Text(item.title, style: AppText.of(11))),
                    ],
                  ),
                ),
              ),
          ],
          if (!a.isCompleted) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: p.warning,
                side: BorderSide(color: p.warning),
              ),
              onPressed: () => showExtendDeadlineSheet(context, a),
              child: Text(context.tr('extend_deadline_btn')),
            ),
          ],
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------- projects --

class _ProjectsTab extends ConsumerWidget {
  const _ProjectsTab({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final projects =
        data.projects.where((x) => x.courseId == course.id).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_project_${course.id}',
        onPressed: () => showProjectSheet(context, courseId: course.id),
        icon: const Icon(Icons.add),
        label: Text(context.tr('add_project')),
      ),
      body: projects.isEmpty
          ? EmptyState(
              icon: Icons.account_tree_outlined,
              title: context.tr('empty_projects_title'),
              message: context.tr('empty_projects_msg'),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: projects.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) =>
                  _ProjectCard(project: projects[i], data: data),
            ),
    );
  }
}

class _ProjectCard extends ConsumerWidget {
  const _ProjectCard({required this.project, required this.data});
  final Project project;
  final AppData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final f = context.fmt;
    final now = ref.watch(clockProvider);
    final phases = data.phasesOf(project.id);
    final doneCount = phases.where((ph) => ph.isCompleted).length;
    final progress = phases.isEmpty ? 0.0 : doneCount / phases.length;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(project.title,
                    style: AppText.of(14, w: FontWeight.w700)),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: context.tr('edit'),
                onPressed: () => showProjectSheet(context, existing: project),
                icon: Icon(Icons.edit_outlined,
                    size: 18, color: p.onSurfaceVariant),
              ),
            ],
          ),
          if ((project.description ?? '').isNotEmpty)
            Text(project.description!,
                style: AppText.of(11).copyWith(color: p.onSurfaceVariant)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: AppProgressBar(value: progress)),
              const SizedBox(width: 8),
              Text(
                context.tr('phase_x_of_y',
                    {'x': f.digits(doneCount), 'y': f.digits(phases.length)}),
                style: AppText.of(10, w: FontWeight.w700)
                    .copyWith(color: p.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final ph in phases) ...[
            _PhaseTile(phase: ph, data: data, now: now),
            const SizedBox(height: 8),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => showPhaseSheet(context, projectId: project.id),
              icon: const Icon(Icons.add, size: 18),
              label: Text(context.tr('add_phase')),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhaseTile extends ConsumerWidget {
  const _PhaseTile(
      {required this.phase, required this.data, required this.now});
  final ProjectPhase phase;
  final AppData data;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final f = context.fmt;
    final n = ref.read(appDataProvider.notifier);
    final tasks = data.tasksOf(phase.id);
    final status = phaseStatus(phase, tasks, now);
    final due = DateTime.fromMillisecondsSinceEpoch(phase.deadline);
    final done = tasks.where((t) => t.isCompleted).length;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.isDark ? p.containerLow : p.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: p.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: phase.isCompleted,
                visualDensity: VisualDensity.compact,
                onChanged: (_) => n.togglePhaseCompleted(phase.id),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => showPhaseSheet(context,
                      projectId: phase.projectId, existing: phase),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(phase.title,
                          style: AppText.of(12, w: FontWeight.w700).copyWith(
                              decoration: phase.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null)),
                      Text(
                        '${f.dateTime(due)} • ${dueLabel(context, due, now, completed: phase.isCompleted)}',
                        style:
                            AppText.of(10).copyWith(color: p.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              StatusBadge(status: status),
            ],
          ),
          if ((phase.description ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, top: 2),
              child: Text(phase.description!,
                  style: AppText.of(11).copyWith(color: p.onSurfaceVariant)),
            ),
          if (tasks.isNotEmpty) ...[
            const SizedBox(height: 4),
            for (final t in tasks)
              InkWell(
                onLongPress: () => n.deleteTask(t.id),
                child: Row(
                  children: [
                    Checkbox(
                      value: t.isCompleted,
                      visualDensity: VisualDensity.compact,
                      onChanged: (_) => n.toggleTask(t.id),
                    ),
                    Expanded(
                      child: Text(t.title,
                          style: AppText.of(12).copyWith(
                              decoration: t.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: t.isCompleted
                                  ? p.onSurfaceVariant
                                  : p.onSurface)),
                    ),
                  ],
                ),
              ),
          ],
          Row(
            children: [
              TextButton.icon(
                style:
                    TextButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: () async {
                  final t = await askText(context,
                      title: context.tr('add_task'),
                      hint: context.tr('task_hint'));
                  if (t != null && t.isNotEmpty) n.addTask(phase.id, t);
                },
                icon: const Icon(Icons.add, size: 16),
                label: Text(context.tr('add_task')),
              ),
              const Spacer(),
              if (tasks.isNotEmpty)
                Text(
                  context.tr('x_of_y',
                      {'x': f.digits(done), 'y': f.digits(tasks.length)}),
                  style: AppText.of(10, w: FontWeight.w700)
                      .copyWith(color: p.onSurfaceVariant),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------------- exams --

class _ExamsTab extends ConsumerWidget {
  const _ExamsTab({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final now = ref.watch(clockProvider);
    final p = context.pal;
    final f = context.fmt;
    final exams = data.exams.where((e) => e.courseId == course.id).toList()
      ..sort((a, b) => a.examDate.compareTo(b.examDate));

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_exam_${course.id}',
        onPressed: () => showExamSheet(context, courseId: course.id),
        icon: const Icon(Icons.add),
        label: Text(context.tr('add_exam')),
      ),
      body: exams.isEmpty
          ? EmptyState(
              icon: Icons.quiz_outlined,
              title: context.tr('empty_exams_title'),
              message: context.tr('empty_exams_msg'),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: exams.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final e = exams[i];
                final past = DateTime.fromMillisecondsSinceEpoch(e.examDate)
                    .isBefore(now);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExamAlertCard(
                      exam: e,
                      course: course,
                      now: now,
                      onTap: () => showExamSheet(context, existing: e),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${context.tr('exam_type')}: ${context.tr(_typeKey(e.examType))}'
                            '${(e.seatNumber ?? '').isEmpty ? '' : ' • ${context.tr('seat_number')}: ${f.digits(e.seatNumber!)}'}',
                            style: AppText.of(11)
                                .copyWith(color: p.onSurfaceVariant),
                          ),
                          if ((e.topics ?? '').isNotEmpty)
                            Text('${context.tr('exam_topics')}: ${e.topics}',
                                style: AppText.of(11)
                                    .copyWith(color: p.onSurfaceVariant)),
                          if (!past) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Text(context.tr('prep_progress'),
                                    style: AppText.of(11, w: FontWeight.w700)),
                                const Spacer(),
                                Text(
                                    '${f.digits(e.prepPercent)}${context.isFa ? '٪' : '%'}',
                                    style: AppText.of(11, w: FontWeight.w700)),
                              ],
                            ),
                            Slider(
                              value: e.prepPercent.toDouble(),
                              min: 0,
                              max: 100,
                              divisions: 20,
                              onChanged: (v) => ref
                                  .read(appDataProvider.notifier)
                                  .updateExam(
                                      e.copyWith(prepPercent: v.round())),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  String _typeKey(ExamType t) => switch (t) {
        ExamType.midterm => 'exam_midterm',
        ExamType.finalExam => 'exam_final',
        ExamType.quiz => 'exam_quiz',
      };
}
