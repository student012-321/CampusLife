import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/academic.dart';
import '../../data/models/exam_event.dart';
import '../../logic/status.dart';
import 'common.dart';

/// "5 days left" / "Tomorrow" / "2 days overdue" label for a due date.
String dueLabel(BuildContext context, DateTime due, DateTime now,
    {bool completed = false}) {
  final f = context.fmt;
  final days = daysUntil(due, now);
  if (completed) return context.tr('done');
  if (due.isBefore(now) && days == 0) return context.tr('due_passed_today');
  if (days < 0) return context.tr('days_overdue', {'n': f.digits(-days)});
  if (days == 0) return context.tr('today');
  if (days == 1) return context.tr('tomorrow');
  return context.tr('days_left', {'n': f.digits(days)});
}

/// Class card (design "ClassCard"): accent bar, course info, time tag.
/// The timetable shows the whole time range ([showRange]).
class ClassCard extends StatelessWidget {
  const ClassCard({
    super.key,
    required this.session,
    required this.course,
    this.onTap,
    this.isNow = false,
    this.hasConflict = false,
    this.showRange = false,
  });

  final TimetableSession session;
  final Course course;
  final VoidCallback? onTap;
  final bool isNow;
  final bool hasConflict;
  final bool showRange;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final f = context.fmt;
    final color = context.courseColor(course.colorHex);
    final time = showRange
        ? '${f.hm(session.startTime)} - ${f.hm(session.endTime)}'
        : f.hm(session.startTime);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      borderColor: isNow ? color : null,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 5,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(3)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(course.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.of(13, w: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    '${context.tr('class_word')} ${session.classroom} • ${course.instructor}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.of(11).copyWith(color: p.onSurfaceVariant),
                  ),
                  if (session.topic != null && session.topic!.isNotEmpty)
                    Text(
                      '${context.tr('topic')}: ${session.topic}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.of(10, w: FontWeight.w500)
                          .copyWith(color: p.primary),
                    ),
                  if (hasConflict)
                    Row(children: [
                      Icon(Icons.warning_amber_rounded,
                          size: 13, color: p.warning),
                      const SizedBox(width: 4),
                      Text(context.tr('time_conflict'),
                          style: AppText.of(10, w: FontWeight.w700)
                              .copyWith(color: p.warning)),
                    ]),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: showRange ? null : color.o(p.isDark ? 0.22 : 0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  time,
                  style:
                      AppText.of(11, w: FontWeight.w700).copyWith(color: color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small rectangular badge of the design (radius 4), e.g. "extended until".
class DueBadge extends StatelessWidget {
  const DueBadge({super.key, required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: color.o(context.pal.isDark ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text,
          style: AppText.of(10, w: FontWeight.w700).copyWith(color: color)),
    );
  }
}

/// Deadline card (design "AssignmentCard"): title + badge, one info line and
/// a progress bar. Used for assignments and project phases.
class DeadlineCard extends StatelessWidget {
  const DeadlineCard({
    super.key,
    required this.title,
    this.courseTitle,
    required this.due,
    required this.now,
    required this.status,
    required this.progress,
    this.progressLabel,
    this.onTap,
  });

  final String title;
  final String? courseTitle;
  final DateTime due;
  final DateTime now;
  final AcademicStatus status;
  final double progress;
  final String? progressLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final f = context.fmt;
    final (badge, badgeColor) = switch (status) {
      AcademicStatus.completed => (context.tr('done'), p.success),
      AcademicStatus.overdue => (dueLabel(context, due, now), p.error),
      AcademicStatus.extended => (
          context.tr('extended_until', {'date': f.dayMonth(due)}),
          p.warning
        ),
      _ => (context.tr('due_on', {'date': f.dayMonth(due)}), p.primary),
    };
    final info = [
      if (courseTitle != null) courseTitle!,
      if (progressLabel != null)
        context.tr('progress_is', {'p': progressLabel}),
      if (status != AcademicStatus.completed &&
          status != AcademicStatus.overdue)
        dueLabel(context, due, now),
    ].join(' • ');
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.of(13, w: FontWeight.w700)),
              ),
              const SizedBox(width: 8),
              DueBadge(text: badge, color: badgeColor),
            ],
          ),
          const SizedBox(height: 6),
          Text(info,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.of(11).copyWith(color: p.onSurfaceVariant)),
          const SizedBox(height: 8),
          AppProgressBar(
              value: progress,
              height: 5,
              color:
                  status == AcademicStatus.completed ? p.success : p.primary),
        ],
      ),
    );
  }
}

/// Purple highlighted exam card (ExamAlertCard of the design).
class ExamAlertCard extends StatelessWidget {
  const ExamAlertCard({
    super.key,
    required this.exam,
    this.course,
    required this.now,
    this.onTap,
  });

  final Exam exam;
  final Course? course;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final f = context.fmt;
    final due = DateTime.fromMillisecondsSinceEpoch(exam.examDate);
    return AppCard(
      onTap: onTap,
      color: p.tertiaryContainer,
      borderColor: p.tertiary,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.star_border_rounded,
              color: p.onTertiaryContainer, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    context.tr('exam_left', {
                      'title': exam.title,
                      'left': dueLabel(context, due, now)
                    }),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.of(13, w: FontWeight.w700)
                        .copyWith(color: p.onTertiaryContainer)),
                const SizedBox(height: 2),
                Text(
                  '${f.dateTime(due)} • ${exam.classroom}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.of(11).copyWith(color: p.onTertiaryContainer),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Event tile used on the dashboard and in the events list.
class EventTile extends StatelessWidget {
  const EventTile({super.key, required this.event, this.onTap});
  final AppEvent event;
  final VoidCallback? onTap;

  static IconData iconOf(EventCategory c) => switch (c) {
        EventCategory.academic => Icons.school_outlined,
        EventCategory.workshop => Icons.build_circle_outlined,
        EventCategory.seminar => Icons.record_voice_over_outlined,
        EventCategory.cultural => Icons.theater_comedy_outlined,
        EventCategory.sports => Icons.sports_soccer_outlined,
        EventCategory.personal => Icons.person_outline,
        EventCategory.other => Icons.event_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final f = context.fmt;
    final due = DateTime.fromMillisecondsSinceEpoch(event.eventDate);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          IconBox(icon: iconOf(event.category), color: p.secondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.of(13, w: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  '${f.fullDate(due)} • ${f.time(due)}${event.location.isEmpty ? '' : ' • ${event.location}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.of(11).copyWith(color: p.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (event.hasReminder)
            Icon(Icons.notifications_active_outlined,
                size: 16, color: p.onSurfaceVariant),
        ],
      ),
    );
  }
}
