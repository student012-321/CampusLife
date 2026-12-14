import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fmt.dart';
import '../../data/models/academic.dart';
import '../../data/semester_title.dart';
import '../../providers/app_providers.dart';
import '../widgets/common.dart';
import '../widgets/form_widgets.dart';

/// Active semester, "end semester" flow and the archive of old semesters.
class SemesterScreen extends ConsumerWidget {
  const SemesterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final p = context.pal;
    final f = context.fmt;
    final active = data.activeSemester;
    final archived = data.semesters.where((s) => s.isArchived).toList()
      ..sort((a, b) => b.endDate.compareTo(a.endDate));

    return Scaffold(
      appBar: PageAppBar(title: context.tr('semester_management')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(title: context.tr('active_semester')),
          const SizedBox(height: 10),
          if (active == null)
            AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.school_outlined,
                title: context.tr('no_active_semester'),
                actionLabel: context.tr('new_semester'),
                onAction: () => ref
                    .read(appDataProvider.notifier)
                    .ensureActiveSemester(context.lang),
              ),
            )
          else
            AppCard(
              borderColor: p.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(active.title,
                            style: AppText.of(15, w: FontWeight.w700)),
                      ),
                      IconButton(
                        tooltip: context.tr('edit'),
                        icon: Icon(Icons.edit_outlined,
                            size: 20, color: p.onSurfaceVariant),
                        onPressed: () => showFormSheet(context,
                            (_) => _EditSemesterSheet(semester: active)),
                      ),
                    ],
                  ),
                  InfoRow(
                      icon: Icons.date_range_outlined,
                      label: context.tr('period'),
                      value:
                          '${f.date(DateTime.fromMillisecondsSinceEpoch(active.startDate))} – ${f.date(DateTime.fromMillisecondsSinceEpoch(active.endDate))}'),
                  InfoRow(
                      icon: Icons.menu_book_outlined,
                      label: context.tr('courses_title'),
                      value: f.digits(data.activeCourses.length)),
                  InfoRow(
                      icon: Icons.scale_outlined,
                      label: context.tr('kpi_units'),
                      value: f.digits(data.activeCredits)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: p.error,
                          foregroundColor: Colors.white),
                      onPressed: () => _endSemester(context, ref),
                      icon: const Icon(Icons.flag_outlined, size: 18),
                      label: Text(context.tr('end_semester')),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          SectionHeader(title: context.tr('archive')),
          const SizedBox(height: 10),
          if (archived.isEmpty)
            AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.inventory_2_outlined,
                title: context.tr('empty_archive'),
              ),
            )
          else
            for (final s in archived) ...[
              AppCard(
                onTap: () => _showArchived(context, ref, s),
                child: Row(
                  children: [
                    IconBox(
                        icon: Icons.inventory_2_outlined,
                        color: p.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.title,
                              style: AppText.of(13, w: FontWeight.w700)),
                          Text(
                            '${context.tr('kpi_units')}: ${f.digits(s.totalCredits)}'
                            '${s.gpa == null ? '' : ' • ${context.tr('semester_gpa')}: ${f.number(s.gpa!, decimals: 2)}'}',
                            style: AppText.of(11)
                                .copyWith(color: p.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: p.onSurfaceVariant),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Future<void> _endSemester(BuildContext context, WidgetRef ref) async {
    final gpaController = TextEditingController();
    final result = await showDialog<double?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('end_semester'),
            style: AppText.of(16, w: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ctx.tr('end_semester_msg'), style: AppText.of(12)),
            const SizedBox(height: 12),
            TextField(
              controller: gpaController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                  labelText: ctx.tr('semester_gpa'),
                  hintText: ctx.tr('optional')),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: ctx.pal.error,
                foregroundColor: Colors.white,
                minimumSize: const Size(80, 40)),
            onPressed: () {
              final t = Fmt.toAscii(gpaController.text.trim());
              final v = double.tryParse(t);
              if (t.isNotEmpty && (v == null || v < 0 || v > 20)) {
                showSnack(ctx, ctx.tr('gpa_invalid'));
                return;
              }
              Navigator.pop(ctx, v ?? -1);
            },
            child: Text(ctx.tr('end_semester')),
          ),
        ],
      ),
    );
    gpaController.dispose();
    if (result == null) return;
    final gpa = result < 0 ? null : result;
    ref.read(appDataProvider.notifier).endSemester(
          gpa: gpa,
          newTitle: defaultSemesterTitle(
              DateTime.now().add(const Duration(days: 120)), context.lang),
        );
    if (context.mounted) showSnack(context, context.tr('semester_ended'));
  }

  void _showArchived(BuildContext context, WidgetRef ref, Semester s) {
    final data = ref.read(appDataProvider);
    final courses = data.coursesOfSemester(s.id);
    final f = context.fmt;
    final p = context.pal;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.title, style: AppText.of(16, w: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                '${f.date(DateTime.fromMillisecondsSinceEpoch(s.startDate))} – ${f.date(DateTime.fromMillisecondsSinceEpoch(s.endDate))}',
                style: AppText.of(11).copyWith(color: p.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              if (courses.isEmpty)
                Text(context.tr('no_courses_in_semester'),
                    style: AppText.of(12).copyWith(color: p.onSurfaceVariant))
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final c in courses)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                              radius: 6,
                              backgroundColor: ctx.courseColor(c.colorHex)),
                          title: Text(c.title,
                              style: AppText.of(13, w: FontWeight.w700)),
                          subtitle: Text(c.instructor),
                          trailing: Text(
                              ctx.tr('n_units', {'n': f.digits(c.credits)})),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: p.error,
                    side: BorderSide(color: p.error.o(0.5))),
                onPressed: () async {
                  final ok = await confirmDialog(
                    ctx,
                    title: ctx.tr('delete_semester'),
                    message: ctx.tr('delete_semester_msg'),
                    confirmLabel: ctx.tr('delete'),
                    destructive: true,
                  );
                  if (ok && ctx.mounted) {
                    ref.read(appDataProvider.notifier).deleteSemester(s.id);
                    Navigator.pop(ctx);
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(context.tr('delete_semester')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditSemesterSheet extends ConsumerStatefulWidget {
  const _EditSemesterSheet({required this.semester});
  final Semester semester;

  @override
  ConsumerState<_EditSemesterSheet> createState() => _EditSemesterSheetState();
}

class _EditSemesterSheetState extends ConsumerState<_EditSemesterSheet> {
  late final _title = TextEditingController(text: widget.semester.title);
  late DateTime _start =
      DateTime.fromMillisecondsSinceEpoch(widget.semester.startDate);
  late DateTime _end =
      DateTime.fromMillisecondsSinceEpoch(widget.semester.endDate);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      title: context.tr('edit_semester'),
      onSubmit: () {
        if (_title.text.trim().isEmpty) {
          showSnack(context, context.tr('field_required'));
          return;
        }
        if (!_end.isAfter(_start)) {
          showSnack(context, context.tr('end_after_start_date'));
          return;
        }
        final n = ref.read(appDataProvider.notifier);
        n.renameSemester(widget.semester.id, _title.text.trim());
        n.updateSemesterDates(widget.semester.id, _start, _end);
        Navigator.pop(context);
      },
      children: [
        AppTextField(
            controller: _title,
            label: context.tr('semester_title'),
            required: true),
        DateTimeField(
          label: context.tr('start_date'),
          value: _start,
          withTime: false,
          onChanged: (v) => setState(() => _start = v),
        ),
        DateTimeField(
          label: context.tr('end_date'),
          value: _end,
          withTime: false,
          onChanged: (v) => setState(() => _end = v),
        ),
      ],
    );
  }
}
