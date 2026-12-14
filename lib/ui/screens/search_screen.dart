import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/fmt.dart';
import '../../providers/app_providers.dart';
import '../sheets/exam_event_sheets.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import 'assignment_detail_screen.dart';
import 'course_details_screen.dart';

enum _Scope { all, courses, assignments, projects, exams, events }

/// Global search over courses, assignments, projects, exams and events.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  _Scope _scope = _Scope.all;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _match(String q, Iterable<String?> fields) {
    final needle = Fmt.toAscii(q).toLowerCase();
    return fields
        .any((f) => f != null && Fmt.toAscii(f).toLowerCase().contains(needle));
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final p = context.pal;
    final f = context.fmt;
    final q = _controller.text.trim();

    final courses = q.isEmpty
        ? []
        : data.activeCourses
            .where((c) => _match(q, [c.title, c.code, c.instructor]))
            .toList();
    final assignments = q.isEmpty
        ? []
        : data.activeAssignments
            .where((a) => _match(q, [a.title, a.description]))
            .toList();
    final projects = q.isEmpty
        ? []
        : data.activeProjects
            .where((x) => _match(q, [x.title, x.description]))
            .toList();
    final exams = q.isEmpty
        ? []
        : data.activeExams
            .where((e) => _match(q, [e.title, e.topics, e.notes]))
            .toList();
    final events = q.isEmpty
        ? []
        : data.events
            .where((e) =>
                _match(q, [e.title, e.location, e.organizer, e.description]))
            .toList();

    final total = courses.length +
        assignments.length +
        projects.length +
        exams.length +
        events.length;
    bool show(_Scope s) => _scope == _Scope.all || _scope == s;

    String label(_Scope s, int count) =>
        '${context.tr('scope_${s.name}')} (${f.digits(count)})';

    Widget group(String title, List<Widget> tiles) => tiles.isEmpty
        ? const SizedBox.shrink()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 8),
                child: Text(title,
                    style: AppText.of(12, w: FontWeight.w700)
                        .copyWith(color: p.onSurfaceVariant)),
              ),
              ...tiles,
            ],
          );

    Widget result(IconData icon, Color color, String title, String? sub,
            VoidCallback onTap) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            onTap: onTap,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                IconBox(icon: icon, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.of(13, w: FontWeight.w700)),
                      if (sub != null && sub.isNotEmpty)
                        Text(sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.of(11)
                                .copyWith(color: p.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: PageAppBar(title: context.tr('search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              style: AppText.of(13),
              decoration: InputDecoration(
                hintText: context.tr('search_hint'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: q.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _controller.clear()),
                      ),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide(color: p.outlineVariant)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide(color: p.outlineVariant)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide(color: p.primary, width: 1.6)),
              ),
            ),
          ),
          if (q.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final s in _Scope.values) ...[
                    FilterPill(
                      label: label(
                          s,
                          switch (s) {
                            _Scope.all => total,
                            _Scope.courses => courses.length,
                            _Scope.assignments => assignments.length,
                            _Scope.projects => projects.length,
                            _Scope.exams => exams.length,
                            _Scope.events => events.length,
                          }),
                      selected: _scope == s,
                      onTap: () => setState(() => _scope = s),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          Expanded(
            child: q.isEmpty
                ? EmptyState(
                    icon: Icons.search,
                    title: context.tr('search_start_title'),
                    message: context.tr('search_start_msg'))
                : total == 0
                    ? EmptyState(
                        icon: Icons.search_off,
                        title: context.tr('no_results'),
                        message: context.tr('no_results_msg', {'q': q}))
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          if (show(_Scope.courses))
                            group(context.tr('scope_courses'), [
                              for (final c in courses)
                                result(
                                    Icons.menu_book_outlined,
                                    context.courseColor(c.colorHex),
                                    c.title,
                                    [c.code, c.instructor]
                                        .where((e) => e.isNotEmpty)
                                        .join(' • '),
                                    () => openCourse(context, c.id)),
                            ]),
                          if (show(_Scope.assignments))
                            group(context.tr('scope_assignments'), [
                              for (final a in assignments)
                                result(
                                    Icons.assignment_outlined,
                                    p.warning,
                                    a.title,
                                    data.courseById(a.courseId)?.title,
                                    () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                AssignmentDetailScreen(
                                                    assignmentId: a.id)))),
                            ]),
                          if (show(_Scope.projects))
                            group(context.tr('scope_projects'), [
                              for (final x in projects)
                                result(
                                    Icons.account_tree_outlined,
                                    p.primary,
                                    x.title,
                                    data.courseById(x.courseId)?.title,
                                    () => openCourse(context, x.courseId,
                                        tab: CourseTab.projects)),
                            ]),
                          if (show(_Scope.exams))
                            group(context.tr('scope_exams'), [
                              for (final e in exams)
                                result(
                                    Icons.quiz_outlined,
                                    p.tertiary,
                                    e.title,
                                    '${data.courseById(e.courseId)?.title ?? ''} • ${f.dateTime(DateTime.fromMillisecondsSinceEpoch(e.examDate))}',
                                    () => openCourse(context, e.courseId,
                                        tab: CourseTab.exams)),
                            ]),
                          if (show(_Scope.events))
                            group(context.tr('scope_events'), [
                              for (final e in events)
                                result(
                                    EventTile.iconOf(e.category),
                                    p.secondary,
                                    e.title,
                                    f.dateTime(
                                        DateTime.fromMillisecondsSinceEpoch(
                                            e.eventDate)),
                                    () => showEventSheet(context, existing: e)),
                            ]),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
