import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/calendar_system.dart';
import '../../logic/conflicts.dart';
import '../../providers/app_providers.dart';
import '../sheets/course_sheets.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import 'course_details_screen.dart';

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  /// Selected weekday (1 = Saturday ... 7 = Friday); null = today.
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final now = ref.watch(clockProvider);
    final p = context.pal;
    final f = context.fmt;
    final weekStart = context.weekStart;
    final todayDow = persianWeekday(now);
    final selected = _selected ?? todayDow;

    final days = [
      for (var i = 0; i < 7; i++) (weekStart - 1 + i) % 7 + 1,
    ];

    final courses = {for (final c in data.activeCourses) c.id: c};
    final all = data.activeSessions;
    final conflicts = conflictingSessionIds(all);
    final daySessions = all.where((s) => s.dayOfWeek == selected).toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    final nowMinutes = now.hour * 60 + now.minute;
    final isToday = selected == todayDow;

    // Where to insert the "now" marker (index in daySessions).
    var nowIndex = daySessions.length;
    for (var i = 0; i < daySessions.length; i++) {
      if (nowMinutes < daySessions[i].endMinutes) {
        nowIndex = i;
        break;
      }
    }

    Widget nowLine() => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                    color: p.error, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  '${context.tr('now')} ${f.time(now)}',
                  style: AppText.of(10, w: FontWeight.w700)
                      .copyWith(color: p.isDark ? Colors.black : Colors.white),
                ),
              ),
              Expanded(child: Container(height: 1.5, color: p.error)),
            ],
          ),
        );

    return Scaffold(
      appBar: PageAppBar(
        showBack: false,
        title: context.tr('timetable_title'),
        subtitle: data.activeSemester?.title,
        actions: [
          if (conflicts.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Tooltip(
                message: context.tr('time_conflict'),
                child: Icon(Icons.warning_amber_rounded, color: p.warning),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () {
          if (data.activeCourses.isEmpty) {
            showSnack(context, context.tr('add_course_first'));
            showCourseSheet(context);
          } else {
            showSessionSheet(context, initialDay: selected);
          }
        },
        icon: const Icon(Icons.add),
        label: Text(context.tr('add_session')),
      ),
      body: Column(
        children: [
          // Week strip
          Container(
            color: p.surface,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                for (final d in days)
                  Expanded(
                    child: _DayPill(
                      dow: d,
                      selected: d == selected,
                      isToday: d == todayDow,
                      onTap: () => setState(() => _selected = d),
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: p.outlineVariant),
          Expanded(
            child: data.activeCourses.isEmpty
                ? EmptyState(
                    icon: Icons.schedule,
                    title: context.tr('empty_timetable_title'),
                    message: context.tr('empty_timetable_msg'),
                    actionLabel: context.tr('add_course'),
                    onAction: () => showCourseSheet(context),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                    children: [
                      if (daySessions.isEmpty)
                        AppCard(
                          child: EmptyState(
                            compact: true,
                            icon: Icons.free_breakfast_outlined,
                            title: context.tr('no_class_this_day'),
                            message: context.tr('no_class_today_msg'),
                          ),
                        )
                      else
                        for (var i = 0; i <= daySessions.length; i++) ...[
                          if (isToday && i == nowIndex) nowLine(),
                          if (i < daySessions.length &&
                              courses[daySessions[i].courseId] != null) ...[
                            ClassCard(
                              session: daySessions[i],
                              showRange: true,
                              course: courses[daySessions[i].courseId]!,
                              hasConflict:
                                  conflicts.contains(daySessions[i].id),
                              isNow: isToday &&
                                  nowMinutes >= daySessions[i].startMinutes &&
                                  nowMinutes < daySessions[i].endMinutes,
                              onTap: () =>
                                  _openSession(context, daySessions[i]),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  void _openSession(BuildContext context, session) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(context.tr('open_course')),
              onTap: () {
                Navigator.pop(ctx);
                openCourse(context, session.courseId);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(context.tr('edit_session')),
              onTap: () {
                Navigator.pop(ctx);
                showSessionSheet(context, existing: session);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.dow,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final int dow;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  /// Short day names exactly as written in the design.
  static const _fa = [
    'شنبه',
    '۱شنبه',
    '۲شنبه',
    '۳شنبه',
    '۴شنبه',
    '۵شنبه',
    'جمعه'
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final label = context.isFa ? _fa[dow - 1] : context.fmt.weekdayShort(dow);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? p.primary : p.containerLow,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                  color: selected || isToday ? p.primary : p.outlineVariant),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  style: AppText.of(11, w: FontWeight.w700).copyWith(
                      color: selected ? p.onPrimary : p.onSurfaceVariant)),
            ),
          ),
        ),
      ),
    );
  }
}
