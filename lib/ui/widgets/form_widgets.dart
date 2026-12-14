import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/calendar_system.dart';
import 'common.dart';
import 'month_grid.dart';

/// Wrapper for modal bottom sheets that contain a form.
Future<T?> showFormSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: builder(ctx),
    ),
  );
}

/// Standard layout of a form sheet: title, scrollable fields, action buttons.
class FormSheet extends StatelessWidget {
  const FormSheet({
    super.key,
    required this.title,
    required this.children,
    required this.onSubmit,
    this.submitLabel,
    this.onDelete,
    this.formKey,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback onSubmit;
  final String? submitLabel;
  final VoidCallback? onDelete;
  final GlobalKey<FormState>? formKey;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: AppText.of(16, w: FontWeight.w700)),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final c in children) ...[
                      c,
                      const SizedBox(height: 12)
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                if (onDelete != null) ...[
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: p.error,
                          side: BorderSide(color: p.error.o(0.5))),
                      onPressed: onDelete,
                      child: Text(context.tr('delete')),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: onSubmit,
                    child: Text(submitLabel ?? context.tr('save')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.required = false,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool required;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      style: AppText.of(13),
      decoration: InputDecoration(
        labelText: required ? '$label *' : label,
        hintText: hint,
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
      validator: validator ??
          (required
              ? (v) => (v == null || v.trim().isEmpty)
                  ? context.tr('field_required')
                  : null
              : null),
    );
  }
}

/// Read-only field that opens a picker when tapped.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.errorText,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          errorText: errorText,
          suffixIcon: Icon(icon, size: 18, color: p.onSurfaceVariant),
        ),
        child: Text(value, style: AppText.of(13)),
      ),
    );
  }
}

/// Date (+ optional time) field using the active calendar (Jalali / Gregorian).
class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.withTime = true,
    this.firstDate,
    this.lastDate,
    this.errorText,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final bool withTime;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    return PickerField(
      label: label,
      value: withTime ? f.dateTime(value) : f.date(value),
      icon: Icons.event_outlined,
      errorText: errorText,
      onTap: () async {
        final date = await showAppDatePicker(
          context,
          initial: value,
          first: firstDate ?? DateTime(2000),
          last: lastDate ?? DateTime(2100),
        );
        if (date == null || !context.mounted) return;
        var result =
            DateTime(date.year, date.month, date.day, value.hour, value.minute);
        if (withTime) {
          final t = await showTimePicker(
            context: context,
            initialTime: TimeOfDay(hour: value.hour, minute: value.minute),
            builder: _time24,
          );
          if (t == null) return;
          result = DateTime(date.year, date.month, date.day, t.hour, t.minute);
        }
        onChanged(result);
      },
    );
  }
}

Widget _time24(BuildContext context, Widget? child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    );

class TimeField extends StatelessWidget {
  const TimeField(
      {super.key,
      required this.label,
      required this.minutes,
      required this.onChanged});
  final String label;
  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return PickerField(
      label: label,
      value: context.fmt.minutesOfDay(minutes),
      icon: Icons.schedule_outlined,
      onTap: () async {
        final t = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
          builder: _time24,
        );
        if (t != null) onChanged(t.hour * 60 + t.minute);
      },
    );
  }
}

/// Date picker dialog that follows the app language: Jalali in Persian,
/// Gregorian in English. Returns the picked day (00:00) or null.
Future<DateTime?> showAppDatePicker(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required DateTime last,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) =>
        _DatePickerDialog(initial: initial, first: first, last: last),
  );
}

class _DatePickerDialog extends StatefulWidget {
  const _DatePickerDialog(
      {required this.initial, required this.first, required this.last});
  final DateTime initial;
  final DateTime first;
  final DateTime last;

  @override
  State<_DatePickerDialog> createState() => _DatePickerDialogState();
}

class _DatePickerDialogState extends State<_DatePickerDialog> {
  late int year;
  late int month;
  late DateTime selected;

  @override
  void initState() {
    super.initState();
    selected = dateOnly(widget.initial);
  }

  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_init) {
      final parts = context.fmt.cal.partsOf(selected);
      year = parts.year;
      month = parts.month;
      _init = true;
    }
  }

  void _shift(int delta) {
    final p = context.fmt.cal.shiftMonth(year, month, delta);
    setState(() {
      year = p.year;
      month = p.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final f = context.fmt;
    final today = dateOnly(DateTime.now());
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => _shift(-1),
                  icon: const Icon(Icons.chevron_left),
                  tooltip: context.tr('prev_month'),
                ),
                Expanded(
                  child: Center(
                    child: Text(f.monthYear(year, month),
                        style: AppText.of(14, w: FontWeight.w700)),
                  ),
                ),
                IconButton(
                  onPressed: () => _shift(1),
                  icon: const Icon(Icons.chevron_right),
                  tooltip: context.tr('next_month'),
                ),
              ],
            ),
            MonthGrid(
              year: year,
              month: month,
              weekStart: context.weekStart,
              rowHeight: 42,
              dayBuilder: (ctx, day) {
                final enabled = !day.isBefore(dateOnly(widget.first)) &&
                    !day.isAfter(widget.last);
                final isSel = isSameDay(day, selected);
                final isToday = isSameDay(day, today);
                return Center(
                  child: GestureDetector(
                    onTap:
                        enabled ? () => setState(() => selected = day) : null,
                    child: Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSel ? p.primary : Colors.transparent,
                        shape: BoxShape.circle,
                        border: isToday && !isSel
                            ? Border.all(color: p.primary)
                            : null,
                      ),
                      child: Text(
                        f.digits(f.cal.partsOf(day).day),
                        style: AppText.of(12,
                                w: isSel ? FontWeight.w700 : FontWeight.w400)
                            .copyWith(
                          color: !enabled
                              ? p.disabled
                              : isSel
                                  ? p.onPrimary
                                  : p.onSurface,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.tr('cancel')),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () =>
                      Navigator.pop(context, dateOnly(DateTime.now())),
                  child: Text(context.tr('today')),
                ),
                const SizedBox(width: 4),
                FilledButton(
                  style:
                      FilledButton.styleFrom(minimumSize: const Size(80, 40)),
                  onPressed: () => Navigator.pop(context, selected),
                  child: Text(context.tr('confirm')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Row of coloured circles to pick a course colour.
class ColorPicker extends StatelessWidget {
  const ColorPicker(
      {super.key, required this.selectedHex, required this.onChanged});
  final String selectedHex;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final hex in CourseColors.hex)
          InkWell(
            onTap: () => onChanged(hex),
            customBorder: const CircleBorder(),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: CourseColors.parse(hex),
                shape: BoxShape.circle,
                border: Border.all(
                  color: hex == selectedHex ? p.onSurface : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: hex == selectedHex
                  ? const Icon(Icons.check, size: 18, color: Colors.white)
                  : null,
            ),
          ),
      ],
    );
  }
}

/// Editable list of one-line text items (checklist entries, phase tasks).
class StringListEditor extends StatelessWidget {
  const StringListEditor({
    super.key,
    required this.controllers,
    required this.onAdd,
    required this.onRemove,
    required this.label,
    required this.hint,
    required this.addLabel,
  });

  final List<TextEditingController> controllers;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final String label;
  final String hint;
  final String addLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppText.of(12, w: FontWeight.w700)
                .copyWith(color: p.onSurfaceVariant)),
        const SizedBox(height: 8),
        for (var i = 0; i < controllers.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controllers[i],
                    style: AppText.of(13),
                    decoration: InputDecoration(hintText: hint),
                  ),
                ),
                IconButton(
                  onPressed: () => onRemove(i),
                  icon: Icon(Icons.close, size: 18, color: p.onSurfaceVariant),
                  tooltip: context.tr('delete'),
                ),
              ],
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 18),
            label: Text(addLabel),
          ),
        ),
      ],
    );
  }
}

/// Dropdown of the active courses.
class CourseDropdown extends StatelessWidget {
  const CourseDropdown({
    super.key,
    required this.courses,
    required this.value,
    required this.onChanged,
  });

  final List<dynamic> courses; // List<Course>
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: '${context.tr('course')} *',
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
      style: AppText.of(13).copyWith(color: context.pal.onSurface),
      items: [
        for (final c in courses)
          DropdownMenuItem<int>(
            value: c.id as int,
            child: Text(c.title as String, overflow: TextOverflow.ellipsis),
          ),
      ],
      validator: (v) => v == null ? context.tr('field_required') : null,
      onChanged: onChanged,
    );
  }
}
