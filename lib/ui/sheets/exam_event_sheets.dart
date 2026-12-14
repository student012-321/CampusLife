import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/calendar_system.dart';
import '../../data/models/exam_event.dart';
import '../../providers/app_providers.dart';
import '../widgets/common.dart';
import '../widgets/form_widgets.dart';

DateTime _inAWeek(int hour) {
  final d = addDays(dateOnly(DateTime.now()), 7);
  return DateTime(d.year, d.month, d.day, hour, 0);
}

// ------------------------------------------------------------------------ exam

Future<void> showExamSheet(BuildContext context,
        {Exam? existing, int? courseId}) =>
    showFormSheet(
        context, (_) => ExamSheet(existing: existing, courseId: courseId));

class ExamSheet extends ConsumerStatefulWidget {
  const ExamSheet({super.key, this.existing, this.courseId});
  final Exam? existing;
  final int? courseId;

  @override
  ConsumerState<ExamSheet> createState() => _ExamSheetState();
}

class _ExamSheetState extends ConsumerState<ExamSheet> {
  final _form = GlobalKey<FormState>();
  late int? _courseId = widget.existing?.courseId ?? widget.courseId;
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _room = TextEditingController(text: widget.existing?.classroom);
  late final _seat = TextEditingController(text: widget.existing?.seatNumber);
  late final _topics = TextEditingController(text: widget.existing?.topics);
  late final _notes = TextEditingController(text: widget.existing?.notes);
  late ExamType _type = widget.existing?.examType ?? ExamType.midterm;
  late DateTime _date = widget.existing == null
      ? _inAWeek(9)
      : DateTime.fromMillisecondsSinceEpoch(widget.existing!.examDate);
  late double _prep = (widget.existing?.prepPercent ?? 0).toDouble();

  @override
  void dispose() {
    for (final c in [_title, _room, _seat, _topics, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final n = ref.read(appDataProvider.notifier);
    String? opt(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final e = widget.existing;
    if (e == null) {
      n.addExam(Exam(
        id: 0,
        courseId: _courseId!,
        title: _title.text.trim(),
        examType: _type,
        examDate: _date.millisecondsSinceEpoch,
        classroom: _room.text.trim(),
        seatNumber: opt(_seat),
        topics: opt(_topics),
        notes: opt(_notes),
        prepPercent: _prep.round(),
      ));
    } else {
      n.updateExam(e.copyWith(
        title: _title.text.trim(),
        examType: _type,
        examDate: _date.millisecondsSinceEpoch,
        classroom: _room.text.trim(),
        seatNumber: _seat.text.trim(),
        topics: _topics.text.trim(),
        notes: _notes.text.trim(),
        prepPercent: _prep.round(),
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final editing = widget.existing != null;
    final p = context.pal;
    return FormSheet(
      formKey: _form,
      title: context.tr(editing ? 'edit_exam' : 'add_exam'),
      onSubmit: _save,
      onDelete: editing
          ? () {
              ref
                  .read(appDataProvider.notifier)
                  .deleteExam(widget.existing!.id);
              Navigator.pop(context);
            }
          : null,
      children: [
        if (!editing)
          CourseDropdown(
            courses: data.activeCourses,
            value: _courseId,
            onChanged: (v) => setState(() => _courseId = v),
          ),
        AppTextField(
            controller: _title,
            label: context.tr('exam_title'),
            required: true),
        SegmentedButton<ExamType>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
                value: ExamType.midterm,
                label: Text(context.tr('exam_midterm'))),
            ButtonSegment(
                value: ExamType.finalExam,
                label: Text(context.tr('exam_final'))),
            ButtonSegment(
                value: ExamType.quiz, label: Text(context.tr('exam_quiz'))),
          ],
          selected: {_type},
          onSelectionChanged: (s) => setState(() => _type = s.first),
        ),
        DateTimeField(
          label: context.tr('exam_datetime'),
          value: _date,
          onChanged: (v) => setState(() => _date = v),
        ),
        Row(
          children: [
            Expanded(
                child: AppTextField(
                    controller: _room, label: context.tr('exam_location'))),
            const SizedBox(width: 10),
            Expanded(
                child: AppTextField(
                    controller: _seat, label: context.tr('seat_number'))),
          ],
        ),
        AppTextField(
            controller: _topics, label: context.tr('exam_topics'), maxLines: 2),
        AppTextField(
            controller: _notes, label: context.tr('description'), maxLines: 2),
        Row(
          children: [
            Text(context.tr('prep_progress'),
                style: AppText.of(12, w: FontWeight.w700)
                    .copyWith(color: p.onSurfaceVariant)),
            const Spacer(),
            Text(
                '${context.fmt.digits(_prep.round())}٪'
                    .replaceAll('٪', context.isFa ? '٪' : '%'),
                style: AppText.of(12, w: FontWeight.w700)),
          ],
        ),
        Slider(
          value: _prep,
          min: 0,
          max: 100,
          divisions: 20,
          onChanged: (v) => setState(() => _prep = v),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------- event

Future<void> showEventSheet(BuildContext context, {AppEvent? existing}) =>
    showFormSheet(context, (_) => EventSheet(existing: existing));

class EventSheet extends ConsumerStatefulWidget {
  const EventSheet({super.key, this.existing});
  final AppEvent? existing;

  @override
  ConsumerState<EventSheet> createState() => _EventSheetState();
}

class _EventSheetState extends ConsumerState<EventSheet> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _location = TextEditingController(text: widget.existing?.location);
  late final _organizer =
      TextEditingController(text: widget.existing?.organizer);
  late final _desc = TextEditingController(text: widget.existing?.description);
  late EventCategory _category =
      widget.existing?.category ?? EventCategory.academic;
  late DateTime _date = widget.existing == null
      ? _inAWeek(16)
      : DateTime.fromMillisecondsSinceEpoch(widget.existing!.eventDate);
  late bool _reminder = widget.existing?.hasReminder ?? true;

  @override
  void dispose() {
    for (final c in [_title, _location, _organizer, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final n = ref.read(appDataProvider.notifier);
    final e = widget.existing;
    String? opt(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    if (e == null) {
      n.addEvent(AppEvent(
        id: 0,
        title: _title.text.trim(),
        description: opt(_desc),
        category: _category,
        eventDate: _date.millisecondsSinceEpoch,
        location: _location.text.trim(),
        hasReminder: _reminder,
        organizer: opt(_organizer),
      ));
    } else {
      n.updateEvent(e.copyWith(
        title: _title.text.trim(),
        description: _desc.text.trim(),
        category: _category,
        eventDate: _date.millisecondsSinceEpoch,
        location: _location.text.trim(),
        hasReminder: _reminder,
        organizer: _organizer.text.trim(),
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return FormSheet(
      formKey: _form,
      title: context.tr(editing ? 'edit_event' : 'add_event'),
      onSubmit: _save,
      onDelete: editing
          ? () {
              ref
                  .read(appDataProvider.notifier)
                  .deleteEvent(widget.existing!.id);
              Navigator.pop(context);
            }
          : null,
      children: [
        AppTextField(
            controller: _title,
            label: context.tr('event_title'),
            required: true),
        DropdownButtonFormField<EventCategory>(
          value: _category,
          decoration: InputDecoration(
            labelText: context.tr('category'),
            floatingLabelBehavior: FloatingLabelBehavior.always,
          ),
          style: AppText.of(13).copyWith(color: context.pal.onSurface),
          items: [
            for (final c in EventCategory.values)
              DropdownMenuItem(
                  value: c, child: Text(context.tr('cat_${c.name}')))
          ],
          onChanged: (v) =>
              setState(() => _category = v ?? EventCategory.other),
        ),
        DateTimeField(
          label: context.tr('event_datetime'),
          value: _date,
          onChanged: (v) => setState(() => _date = v),
        ),
        AppTextField(controller: _location, label: context.tr('location')),
        AppTextField(controller: _organizer, label: context.tr('organizer')),
        AppTextField(
            controller: _desc, label: context.tr('description'), maxLines: 3),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.tr('remind_me'), style: AppText.of(13)),
          value: _reminder,
          onChanged: (v) => setState(() => _reminder = v),
        ),
      ],
    );
  }
}
