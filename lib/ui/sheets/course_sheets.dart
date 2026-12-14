import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/academic.dart';
import '../../logic/conflicts.dart';
import '../../providers/app_providers.dart';
import '../widgets/common.dart';
import '../widgets/form_widgets.dart';

Future<void> showCourseSheet(BuildContext context, {Course? existing}) =>
    showFormSheet(context, (_) => CourseSheet(existing: existing));

class CourseSheet extends ConsumerStatefulWidget {
  const CourseSheet({super.key, this.existing});
  final Course? existing;

  @override
  ConsumerState<CourseSheet> createState() => _CourseSheetState();
}

class _CourseSheetState extends ConsumerState<CourseSheet> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _code = TextEditingController(text: widget.existing?.code);
  late final _instructor =
      TextEditingController(text: widget.existing?.instructor);
  late final _room = TextEditingController(text: widget.existing?.defaultRoom);
  late int _credits = widget.existing?.credits ?? 3;
  late String _color = widget.existing?.colorHex ??
      CourseColors.hex[ref.read(appDataProvider).activeCourses.length %
          CourseColors.hex.length];

  @override
  void dispose() {
    _title.dispose();
    _code.dispose();
    _instructor.dispose();
    _room.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final notifier = ref.read(appDataProvider.notifier);
    final e = widget.existing;
    if (e == null) {
      notifier.addCourse(Course(
        id: 0,
        semesterId: 0,
        title: _title.text.trim(),
        code: _code.text.trim(),
        instructor: _instructor.text.trim(),
        credits: _credits,
        colorHex: _color,
        defaultRoom: _room.text.trim(),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
    } else {
      notifier.updateCourse(e.copyWith(
        title: _title.text.trim(),
        code: _code.text.trim(),
        instructor: _instructor.text.trim(),
        credits: _credits,
        colorHex: _color,
        defaultRoom: _room.text.trim(),
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return FormSheet(
      formKey: _form,
      title: context.tr(editing ? 'edit_course' : 'add_course'),
      onSubmit: _save,
      children: [
        AppTextField(
            controller: _title,
            label: context.tr('course_title'),
            required: true),
        Row(
          children: [
            Expanded(
                child: AppTextField(
                    controller: _code, label: context.tr('course_code'))),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<int>(
                value: _credits,
                decoration: InputDecoration(
                  labelText: context.tr('credits'),
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                ),
                style: AppText.of(13).copyWith(color: context.pal.onSurface),
                items: [
                  for (var i = 1; i <= 6; i++)
                    DropdownMenuItem(
                        value: i, child: Text(context.fmt.digits(i)))
                ],
                onChanged: (v) => setState(() => _credits = v ?? 3),
              ),
            ),
          ],
        ),
        AppTextField(controller: _instructor, label: context.tr('instructor')),
        AppTextField(controller: _room, label: context.tr('default_room')),
        Text(context.tr('course_color'),
            style: AppText.of(12, w: FontWeight.w700)
                .copyWith(color: context.pal.onSurfaceVariant)),
        ColorPicker(
            selectedHex: _color, onChanged: (v) => setState(() => _color = v)),
      ],
    );
  }
}

Future<void> showSessionSheet(
  BuildContext context, {
  TimetableSession? existing,
  int? courseId,
  int? initialDay,
}) =>
    showFormSheet(
        context,
        (_) => SessionSheet(
            existing: existing, courseId: courseId, initialDay: initialDay));

class SessionSheet extends ConsumerStatefulWidget {
  const SessionSheet(
      {super.key, this.existing, this.courseId, this.initialDay});
  final TimetableSession? existing;
  final int? courseId;
  final int? initialDay;

  @override
  ConsumerState<SessionSheet> createState() => _SessionSheetState();
}

class _SessionSheetState extends ConsumerState<SessionSheet> {
  final _form = GlobalKey<FormState>();
  late int? _courseId = widget.existing?.courseId ?? widget.courseId;
  late int _day = widget.existing?.dayOfWeek ?? widget.initialDay ?? 1;
  late int _start = widget.existing?.startMinutes ?? 8 * 60;
  late int _end = widget.existing?.endMinutes ?? 10 * 60;
  late final _room = TextEditingController(text: widget.existing?.classroom);
  late final _topic = TextEditingController(text: widget.existing?.topic);
  late bool _weekly = widget.existing?.repeatWeekly ?? true;

  @override
  void dispose() {
    _room.dispose();
    _topic.dispose();
    super.dispose();
  }

  TimetableSession _draft() => TimetableSession(
        id: widget.existing?.id ?? -1,
        courseId: _courseId ?? 0,
        dayOfWeek: _day,
        startTime: formatHm(_start),
        endTime: formatHm(_end),
        classroom: _room.text.trim(),
        repeatWeekly: _weekly,
        topic: _topic.text.trim().isEmpty ? null : _topic.text.trim(),
      );

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_end <= _start) {
      showSnack(context, context.tr('end_after_start'));
      return;
    }
    final n = ref.read(appDataProvider.notifier);
    final d = _draft();
    if (widget.existing == null) {
      n.addSession(d);
    } else {
      n.updateSession(d);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final f = context.fmt;
    final p = context.pal;
    final conflicts = (_courseId == null || _end <= _start)
        ? <TimetableSession>[]
        : conflictsFor(_draft(), data.activeSessions);
    final names = {for (final c in data.activeCourses) c.id: c.title};
    final order = [
      for (var i = 0; i < 7; i++) ((context.weekStart - 1 + i) % 7) + 1
    ];

    return FormSheet(
      formKey: _form,
      title:
          context.tr(widget.existing == null ? 'add_session' : 'edit_session'),
      onSubmit: _save,
      onDelete: widget.existing == null
          ? null
          : () {
              ref
                  .read(appDataProvider.notifier)
                  .deleteSession(widget.existing!.id);
              Navigator.pop(context);
            },
      children: [
        CourseDropdown(
          courses: data.activeCourses,
          value: _courseId,
          onChanged: (v) => setState(() {
            _courseId = v;
            final c = data.courseById(v ?? -1);
            if (c != null && _room.text.isEmpty)
              _room.text = c.defaultRoom ?? '';
          }),
        ),
        DropdownButtonFormField<int>(
          value: _day,
          decoration: InputDecoration(
            labelText: context.tr('day'),
            floatingLabelBehavior: FloatingLabelBehavior.always,
          ),
          style: AppText.of(13).copyWith(color: p.onSurface),
          items: [
            for (final d in order)
              DropdownMenuItem(value: d, child: Text(f.weekdayName(d)))
          ],
          onChanged: (v) => setState(() => _day = v ?? 1),
        ),
        Row(
          children: [
            Expanded(
              child: TimeField(
                  label: context.tr('start_time'),
                  minutes: _start,
                  onChanged: (v) => setState(() {
                        _start = v;
                        if (_end <= _start)
                          _end = (_start + 120).clamp(0, 23 * 60 + 59);
                      })),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TimeField(
                  label: context.tr('end_time'),
                  minutes: _end,
                  onChanged: (v) => setState(() => _end = v)),
            ),
          ],
        ),
        AppTextField(controller: _room, label: context.tr('classroom')),
        AppTextField(controller: _topic, label: context.tr('topic')),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.tr('repeat_weekly'), style: AppText.of(13)),
          value: _weekly,
          onChanged: (v) => setState(() => _weekly = v),
        ),
        if (conflicts.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: p.warning.o(0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: p.warning.o(0.5)),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: p.warning, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('conflict_with', {
                      'names': conflicts
                          .map((c) => names[c.courseId] ?? '')
                          .toSet()
                          .join('، ')
                    }),
                    style: AppText.of(11, w: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
