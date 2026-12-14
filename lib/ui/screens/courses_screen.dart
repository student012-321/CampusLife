import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/app_data.dart';
import '../../data/models/academic.dart';
import '../../providers/app_providers.dart';
import '../sheets/course_sheets.dart';
import '../widgets/common.dart';
import 'course_details_screen.dart';
import 'search_screen.dart';

enum _CourseFilter { all, satMon, hasProject }

class CoursesScreen extends ConsumerStatefulWidget {
  const CoursesScreen({super.key});

  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  String _query = '';
  _CourseFilter _filter = _CourseFilter.all;

  bool _matches(Course c, AppData data) {
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty &&
        !'${c.title} ${c.instructor} ${c.code}'.toLowerCase().contains(q)) {
      return false;
    }
    return switch (_filter) {
      _CourseFilter.all => true,
      // 1 = Saturday, 3 = Monday
      _CourseFilter.satMon => data.sessions.any(
          (s) => s.courseId == c.id && (s.dayOfWeek == 1 || s.dayOfWeek == 3)),
      _CourseFilter.hasProject => data.projects.any((x) => x.courseId == c.id),
    };
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final f = context.fmt;
    final courses = data.activeCourses;
    final visible = courses.where((c) => _matches(c, data)).toList();
    final p = context.pal;

    Widget chip(_CourseFilter value, String key) => ChoiceChip(
          label:
              Text(context.tr(key), style: AppText.of(11, w: FontWeight.w700)),
          selected: _filter == value,
          showCheckmark: false,
          selectedColor: p.primaryContainer,
          side: BorderSide(
              color: _filter == value ? p.primary : p.outlineVariant),
          shape: const StadiumBorder(),
          onSelected: (_) => setState(() => _filter = value),
        );

    return Scaffold(
      appBar: PageAppBar(
        showBack: false,
        title: context.tr('courses_title'),
        subtitle: context.tr('courses_subtitle', {
          'n': f.digits(courses.length),
          'u': f.digits(data.activeCredits),
        }),
        actions: [
          IconSquare(
            icon: Icons.search,
            tooltip: context.tr('search'),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SearchScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => showCourseSheet(context),
        icon: const Icon(Icons.add),
        label: Text(context.tr('add_course')),
      ),
      body: courses.isEmpty
          ? EmptyState(
              icon: Icons.menu_book_outlined,
              title: context.tr('empty_courses_title'),
              message: context.tr('empty_courses_msg'),
              actionLabel: context.tr('add_course'),
              onAction: () => showCourseSheet(context),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: context.tr('search_course'),
                    prefixIcon: const Icon(Icons.search, size: 20),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, children: [
                  chip(_CourseFilter.all, 'filter_all'),
                  chip(_CourseFilter.satMon, 'filter_sat_mon'),
                  chip(_CourseFilter.hasProject, 'filter_has_project'),
                ]),
                const SizedBox(height: 12),
                if (visible.isEmpty)
                  EmptyState(
                      compact: true,
                      icon: Icons.search_off,
                      title: context.tr('not_found')),
                for (final c in visible) ...[
                  _CourseCard(course: c, data: data),
                  const SizedBox(height: 12),
                ],
              ],
            ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course, required this.data});
  final Course course;
  final AppData data;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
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
    final pending = data.assignments
        .where((a) => a.courseId == course.id && !a.isCompleted)
        .length;
    final projects = data.projects.where((x) => x.courseId == course.id).length;

    final days = sessions
        .map((s) => f.weekdayName(s.dayOfWeek))
        .toSet()
        .join(context.tr('and_word'));
    final scheduleText = sessions.isEmpty
        ? context.tr('no_sessions')
        : '$days • ${f.hm(sessions.first.startTime)}–${f.hm(sessions.first.endTime)}';

    final summary = [
      context.tr('n_assignments_short', {'n': f.digits(pending)}),
      if (projects > 0) context.tr('n_projects', {'n': f.digits(projects)}),
    ].join(' • ');

    return AppCard(
      onTap: () => openCourse(context, course.id),
      padding: const EdgeInsets.all(12),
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
                children: [
                  Text(course.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.of(13, w: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(
                    [course.instructor, scheduleText]
                        .where((e) => e.isNotEmpty)
                        .join(' • '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.of(11).copyWith(color: p.onSurfaceVariant),
                  ),
                  const SizedBox(height: 3),
                  Text(summary,
                      style: AppText.of(10, w: FontWeight.w700)
                          .copyWith(color: color)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Center(
              child: CourseTag(
                title: context.tr('n_units', {'n': f.digits(course.credits)}),
                colorHex: course.colorHex,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
