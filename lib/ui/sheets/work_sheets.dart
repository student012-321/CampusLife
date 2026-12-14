import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/calendar_system.dart';
import '../../data/models/work.dart';
import '../../providers/app_providers.dart';
import '../widgets/common.dart';
import '../widgets/form_widgets.dart';

DateTime _tomorrowEvening() {
  final d = addDays(dateOnly(DateTime.now()), 1);
  return DateTime(d.year, d.month, d.day, 23, 59);
}

// ------------------------------------------------------------------ assignment

Future<void> showAssignmentSheet(BuildContext context,
        {Assignment? existing, int? courseId}) =>
    showFormSheet(context,
        (_) => AssignmentSheet(existing: existing, courseId: courseId));

class AssignmentSheet extends ConsumerStatefulWidget {
  const AssignmentSheet({super.key, this.existing, this.courseId});
  final Assignment? existing;
  final int? courseId;

  @override
  ConsumerState<AssignmentSheet> createState() => _AssignmentSheetState();
}

class _AssignmentSheetState extends ConsumerState<AssignmentSheet> {
  final _form = GlobalKey<FormState>();
  late int? _courseId = widget.existing?.courseId ?? widget.courseId;
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _desc = TextEditingController(text: widget.existing?.description);
  late DateTime _deadline = widget.existing == null
      ? _tomorrowEvening()
      : DateTime.fromMillisecondsSinceEpoch(widget.existing!.originalDeadline);
  final List<TextEditingController> _items = [TextEditingController()];

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    for (final c in _items) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final n = ref.read(appDataProvider.notifier);
    final e = widget.existing;
    if (e == null) {
      n.addAssignment(
        Assignment(
          id: 0,
          courseId: _courseId!,
          title: _title.text.trim(),
          description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
          originalDeadline: _deadline.millisecondsSinceEpoch,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
        [
          for (final c in _items)
            if (c.text.trim().isNotEmpty) c.text.trim()
        ],
      );
    } else {
      n.updateAssignment(e.copyWith(
        title: _title.text.trim(),
        description: _desc.text.trim(),
        originalDeadline: _deadline.millisecondsSinceEpoch,
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final editing = widget.existing != null;
    return FormSheet(
      formKey: _form,
      title: context.tr(editing ? 'edit_assignment' : 'add_assignment'),
      onSubmit: _save,
      children: [
        if (!editing)
          CourseDropdown(
            courses: data.activeCourses,
            value: _courseId,
            onChanged: (v) => setState(() => _courseId = v),
          ),
        AppTextField(
            controller: _title,
            label: context.tr('assignment_title'),
            required: true),
        AppTextField(
            controller: _desc, label: context.tr('description'), maxLines: 3),
        DateTimeField(
          label: context.tr('deadline'),
          value: _deadline,
          onChanged: (v) => setState(() => _deadline = v),
        ),
        if (!editing)
          StringListEditor(
            controllers: _items,
            label: context.tr('checklist'),
            hint: context.tr('checklist_hint'),
            addLabel: context.tr('add_item'),
            onAdd: () => setState(() => _items.add(TextEditingController())),
            onRemove: (i) => setState(() {
              _items.removeAt(i).dispose();
            }),
          ),
      ],
    );
  }
}

// -------------------------------------------------------------- extend deadline

Future<void> showExtendDeadlineSheet(BuildContext context, Assignment a) =>
    showFormSheet(context, (_) => ExtendDeadlineSheet(assignment: a));

class ExtendDeadlineSheet extends ConsumerStatefulWidget {
  const ExtendDeadlineSheet({super.key, required this.assignment});
  final Assignment assignment;

  @override
  ConsumerState<ExtendDeadlineSheet> createState() =>
      _ExtendDeadlineSheetState();
}

class _ExtendDeadlineSheetState extends ConsumerState<ExtendDeadlineSheet> {
  final _reason = TextEditingController();
  late DateTime _newDeadline =
      DateTime.fromMillisecondsSinceEpoch(widget.assignment.effectiveDeadline)
          .add(const Duration(days: 3));

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    final p = context.pal;
    final current = DateTime.fromMillisecondsSinceEpoch(
        widget.assignment.effectiveDeadline);
    final original =
        DateTime.fromMillisecondsSinceEpoch(widget.assignment.originalDeadline);
    final valid = _newDeadline.isAfter(current);
    return FormSheet(
      title: context.tr('extend_deadline'),
      submitLabel: context.tr('confirm_extension'),
      onSubmit: () {
        if (!valid) {
          showSnack(context, context.tr('extension_must_be_later'));
          return;
        }
        ref
            .read(appDataProvider.notifier)
            .extendDeadline(widget.assignment.id, _newDeadline, _reason.text);
        Navigator.pop(context);
      },
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.surfaceVariant,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Column(
            children: [
              InfoRow(
                  icon: Icons.flag_outlined,
                  label: context.tr('official_deadline'),
                  value: f.dateTime(original)),
              InfoRow(
                  icon: Icons.schedule,
                  label: context.tr('current_deadline'),
                  value: f.dateTime(current)),
            ],
          ),
        ),
        DateTimeField(
          label: context.tr('new_deadline'),
          value: _newDeadline,
          errorText: valid ? null : context.tr('extension_must_be_later'),
          onChanged: (v) => setState(() => _newDeadline = v),
        ),
        AppTextField(
          controller: _reason,
          label: context.tr('extension_reason'),
          hint: context.tr('optional'),
          maxLines: 2,
        ),
      ],
    );
  }
}

// --------------------------------------------------------------------- project

Future<void> showProjectSheet(BuildContext context,
        {Project? existing, int? courseId}) =>
    showFormSheet(
        context, (_) => ProjectSheet(existing: existing, courseId: courseId));

class ProjectSheet extends ConsumerStatefulWidget {
  const ProjectSheet({super.key, this.existing, this.courseId});
  final Project? existing;
  final int? courseId;

  @override
  ConsumerState<ProjectSheet> createState() => _ProjectSheetState();
}

class _ProjectSheetState extends ConsumerState<ProjectSheet> {
  final _form = GlobalKey<FormState>();
  late int? _courseId = widget.existing?.courseId ?? widget.courseId;
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _desc = TextEditingController(text: widget.existing?.description);

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final n = ref.read(appDataProvider.notifier);
    final e = widget.existing;
    if (e == null) {
      n.addProject(Project(
        id: 0,
        courseId: _courseId!,
        title: _title.text.trim(),
        description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
    } else {
      n.updateProject(e.copyWith(
          title: _title.text.trim(), description: _desc.text.trim()));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final editing = widget.existing != null;
    return FormSheet(
      formKey: _form,
      title: context.tr(editing ? 'edit_project' : 'add_project'),
      onSubmit: _save,
      onDelete: editing
          ? () {
              ref
                  .read(appDataProvider.notifier)
                  .deleteProject(widget.existing!.id);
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
            label: context.tr('project_title'),
            required: true),
        AppTextField(
            controller: _desc, label: context.tr('description'), maxLines: 3),
      ],
    );
  }
}

// ----------------------------------------------------------------------- phase

Future<void> showPhaseSheet(BuildContext context,
        {required int projectId, ProjectPhase? existing}) =>
    showFormSheet(
        context, (_) => PhaseSheet(projectId: projectId, existing: existing));

class PhaseSheet extends ConsumerStatefulWidget {
  const PhaseSheet({super.key, required this.projectId, this.existing});
  final int projectId;
  final ProjectPhase? existing;

  @override
  ConsumerState<PhaseSheet> createState() => _PhaseSheetState();
}

class _PhaseSheetState extends ConsumerState<PhaseSheet> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _desc = TextEditingController(text: widget.existing?.description);
  late DateTime _deadline = widget.existing == null
      ? addDays(_tomorrowEvening(), 13)
      : DateTime.fromMillisecondsSinceEpoch(widget.existing!.deadline);
  final List<TextEditingController> _tasks = [TextEditingController()];

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    for (final c in _tasks) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final n = ref.read(appDataProvider.notifier);
    final e = widget.existing;
    final desc = _desc.text.trim().isEmpty ? null : _desc.text.trim();
    if (e == null) {
      n.addPhase(
        ProjectPhase(
          id: 0,
          projectId: widget.projectId,
          phaseNumber: 0,
          title: _title.text.trim(),
          description: desc,
          deadline: _deadline.millisecondsSinceEpoch,
        ),
        [
          for (final c in _tasks)
            if (c.text.trim().isNotEmpty) c.text.trim()
        ],
      );
    } else {
      n.updatePhase(e.copyWith(
        title: _title.text.trim(),
        description: desc,
        deadline: _deadline.millisecondsSinceEpoch,
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return FormSheet(
      formKey: _form,
      title: context.tr(editing ? 'edit_phase' : 'add_phase'),
      onSubmit: _save,
      onDelete: editing
          ? () {
              ref
                  .read(appDataProvider.notifier)
                  .deletePhase(widget.existing!.id);
              Navigator.pop(context);
            }
          : null,
      children: [
        AppTextField(
            controller: _title,
            label: context.tr('phase_title'),
            required: true),
        AppTextField(
            controller: _desc, label: context.tr('description'), maxLines: 2),
        DateTimeField(
          label: context.tr('deadline'),
          value: _deadline,
          onChanged: (v) => setState(() => _deadline = v),
        ),
        if (!editing)
          StringListEditor(
            controllers: _tasks,
            label: context.tr('tasks'),
            hint: context.tr('task_hint'),
            addLabel: context.tr('add_item'),
            onAdd: () => setState(() => _tasks.add(TextEditingController())),
            onRemove: (i) => setState(() {
              _tasks.removeAt(i).dispose();
            }),
          ),
      ],
    );
  }
}

/// Small helper so screens can ask for a one-line text (checklist item, ...).
Future<String?> askText(BuildContext context,
    {required String title, required String hint, String? initial}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: AppText.of(15, w: FontWeight.w700)),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          child: Text(context.tr('save')),
        ),
      ],
    ),
  );
}
