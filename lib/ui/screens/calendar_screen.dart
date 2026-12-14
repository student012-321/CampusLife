import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/calendar_system.dart';
import '../../data/models/exam_event.dart';
import '../../logic/agenda.dart';
import '../../providers/app_providers.dart';
import '../sheets/exam_event_sheets.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/month_grid.dart';
import 'assignment_detail_screen.dart';
import 'course_details_screen.dart';
import 'events_screen.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _selected = dateOnly(DateTime.now());
  late int _year;
  late int _month;
  bool _weekView = false;
  AgendaKind? _kind; // null = all
  int? _courseId; // null = all courses
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_init) {
      final p = context.fmt.cal.partsOf(_selected);
      _year = p.year;
      _month = p.month;
      _init = true;
    }
  }

  void _goTo(DateTime d) {
    final p = context.fmt.cal.partsOf(d);
    setState(() {
      _selected = dateOnly(d);
      _year = p.year;
      _month = p.month;
    });
  }

  void _shiftMonth(int delta) {
    final p = context.fmt.cal.shiftMonth(_year, _month, delta);
    setState(() {
      _year = p.year;
      _month = p.month;
      _selected = context.fmt.cal.dateOf(p.year, p.month, 1);
    });
  }

  void _shiftWeek(int delta) => _goTo(addDays(_selected, delta * 7));

  Color _kindColor(AgendaKind k) {
    final p = context.pal;
    return switch (k) {
      AgendaKind.classSession => p.primary,
      AgendaKind.assignment => p.warning,
      AgendaKind.projectPhase => p.error,
      AgendaKind.exam => p.tertiary,
      AgendaKind.event => p.secondary,
    };
  }

  IconData _kindIcon(AgendaItem i) => switch (i.kind) {
        AgendaKind.classSession => Icons.menu_book_outlined,
        AgendaKind.assignment => Icons.assignment_outlined,
        AgendaKind.projectPhase => Icons.account_tree_outlined,
        AgendaKind.exam => Icons.quiz_outlined,
        AgendaKind.event =>
          EventTile.iconOf(eventCategoryFromString(i.eventCategory ?? 'other')),
      };

  void _open(AgendaItem i) {
    switch (i.kind) {
      case AgendaKind.classSession:
        openCourse(context, i.courseId!);
      case AgendaKind.assignment:
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => AssignmentDetailScreen(assignmentId: i.refId)));
      case AgendaKind.projectPhase:
        openCourse(context, i.courseId!, tab: CourseTab.projects);
      case AgendaKind.exam:
        openCourse(context, i.courseId!, tab: CourseTab.exams);
      case AgendaKind.event:
        final e =
            ref.read(appDataProvider).events.where((x) => x.id == i.refId);
        if (e.isNotEmpty) showEventSheet(context, existing: e.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final now = ref.watch(clockProvider);
    final p = context.pal;
    final f = context.fmt;
    final cal = f.cal;
    final weekStart = context.weekStart;

    // Range to load: whole month for the grid / the selected week.
    final monthFirst = cal.dateOf(_year, _month, 1);
    final monthLast = cal.dateOf(_year, _month, cal.daysInMonth(_year, _month));
    final weekOffset = (persianWeekday(_selected) - weekStart + 7) % 7;
    final weekFirst = addDays(_selected, -weekOffset);
    final from = _weekView ? weekFirst : monthFirst;
    final to = _weekView ? addDays(weekFirst, 6) : monthLast;

    var items = buildAgenda(data, from, to, now);
    if (_kind != null) items = items.where((i) => i.kind == _kind).toList();
    if (_courseId != null) {
      items = items.where((i) => i.courseId == _courseId).toList();
    }
    final byDay = <DateTime, List<AgendaItem>>{};
    for (final i in items) {
      byDay.putIfAbsent(dateOnly(i.at), () => []).add(i);
    }

    final title = _weekView
        ? '${f.dayMonth(weekFirst)} – ${f.dayMonth(addDays(weekFirst, 6))}'
        : f.monthYear(_year, _month);

    Widget agendaTile(AgendaItem i) {
      final color = _kindColor(i.kind);
      final timeText = i.kind == AgendaKind.classSession
          ? '${f.time(i.at)}–${f.time(i.end!)}'
          : f.time(i.at);
      final label = switch (i.kind) {
        AgendaKind.classSession => context.tr('kind_class'),
        AgendaKind.assignment => context.tr('kind_assignment'),
        AgendaKind.projectPhase => context.tr('kind_phase'),
        AgendaKind.exam => context.tr('kind_exam'),
        AgendaKind.event => context.tr('kind_event'),
      };
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AppCard(
          onTap: () => _open(i),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              IconBox(icon: _kindIcon(i), color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(i.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.of(13, w: FontWeight.w700).copyWith(
                            decoration:
                                i.isDone ? TextDecoration.lineThrough : null)),
                    Text(
                      '$label • $timeText${(i.subtitle ?? '').isEmpty ? '' : ' • ${i.subtitle}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.of(11).copyWith(color: p.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (i.isDone)
                Icon(Icons.check_circle, color: p.success, size: 20),
            ],
          ),
        ),
      );
    }

    final selectedItems = byDay[_selected] ?? const <AgendaItem>[];

    return Scaffold(
      appBar: PageAppBar(
        showBack: false,
        title: context.tr('calendar_title'),
        subtitle: title,
        actions: [
          IconSquare(
            icon: Icons.event_note_outlined,
            tooltip: context.tr('events'),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const EventsScreen())),
          ),
          const SizedBox(width: 8),
          IconSquare(
            icon: Icons.add,
            tooltip: context.tr('add_event'),
            onTap: () => showEventSheet(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Month / week toggle + navigation
          Row(
            children: [
              SegmentedButton<bool>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: [
                  ButtonSegment(
                      value: false, label: Text(context.tr('monthly'))),
                  ButtonSegment(value: true, label: Text(context.tr('weekly'))),
                ],
                selected: {_weekView},
                onSelectionChanged: (s) => setState(() => _weekView = s.first),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _goTo(DateTime.now()),
                child: Text(context.tr('today')),
              ),
              IconButton(
                tooltip: context.tr('prev_month'),
                onPressed: () => _weekView ? _shiftWeek(-1) : _shiftMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: context.tr('next_month'),
                onPressed: () => _weekView ? _shiftWeek(1) : _shiftMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Type filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterPill(
                    label: context.tr('filter_all'),
                    selected: _kind == null,
                    onTap: () => setState(() => _kind = null)),
                for (final k in AgendaKind.values) ...[
                  const SizedBox(width: 8),
                  FilterPill(
                    label: context.tr('filter_${k.name}'),
                    selected: _kind == k,
                    dotColor: _kindColor(k),
                    onTap: () => setState(() => _kind = _kind == k ? null : k),
                  ),
                ],
              ],
            ),
          ),
          if (data.activeCourses.isNotEmpty) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterPill(
                      label: context.tr('all_courses'),
                      selected: _courseId == null,
                      onTap: () => setState(() => _courseId = null)),
                  for (final c in data.activeCourses) ...[
                    const SizedBox(width: 8),
                    FilterPill(
                      label: c.title,
                      selected: _courseId == c.id,
                      dotColor: context.courseColor(c.colorHex),
                      onTap: () => setState(
                          () => _courseId = _courseId == c.id ? null : c.id),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          if (!_weekView) ...[
            AppCard(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
              child: MonthGrid(
                year: _year,
                month: _month,
                weekStart: weekStart,
                rowHeight: 50,
                dayBuilder: (ctx, day) {
                  final list = byDay[day] ?? const <AgendaItem>[];
                  final isSel = isSameDay(day, _selected);
                  final isToday = isSameDay(day, now);
                  final kinds =
                      list.map((e) => e.kind).toSet().take(3).toList();
                  return InkWell(
                    onTap: () => setState(() => _selected = day),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isSel ? p.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: isToday && !isSel
                              ? Border.all(color: p.primary)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              f.digits(cal.partsOf(day).day),
                              style: AppText.of(13, w: FontWeight.w700)
                                  .copyWith(
                                      color: isSel ? p.onPrimary : p.onSurface),
                            ),
                            const SizedBox(height: 3),
                            SizedBox(
                              height: 6,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final k in kinds)
                                    Container(
                                      width: 5,
                                      height: 5,
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 1),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color:
                                            isSel ? p.onPrimary : _kindColor(k),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(f.fullDate(_selected),
                style: AppText.of(14, w: FontWeight.w700)),
            const SizedBox(height: 10),
            if (selectedItems.isEmpty)
              AppCard(
                child: EmptyState(
                  compact: true,
                  icon: Icons.event_busy_outlined,
                  title: context.tr('nothing_this_day'),
                  actionLabel: context.tr('add_event'),
                  onAction: () => showEventSheet(context),
                ),
              )
            else
              for (final i in selectedItems) agendaTile(i),
          ] else ...[
            for (var d = 0; d < 7; d++) ...[
              Builder(builder: (context) {
                final day = addDays(weekFirst, d);
                final list = byDay[day] ?? const <AgendaItem>[];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8, top: 4),
                      child: Text(
                        f.weekdayDayMonth(day),
                        style: AppText.of(13, w: FontWeight.w700).copyWith(
                            color:
                                isSameDay(day, now) ? p.primary : p.onSurface),
                      ),
                    ),
                    if (list.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(context.tr('nothing_this_day'),
                            style: AppText.of(11)
                                .copyWith(color: p.onSurfaceVariant)),
                      )
                    else
                      for (final i in list) agendaTile(i),
                  ],
                );
              }),
            ],
          ],
        ],
      ),
    );
  }
}
