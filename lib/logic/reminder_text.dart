import '../core/l10n/strings.dart';
import '../core/utils/fmt.dart';
import 'reminder_planner.dart';

/// Title and body of the notification for [r] in language [lang].
({String title, String body}) composeReminder(PlannedReminder r, String lang) {
  final f = Fmt(lang);
  String t(String key, [Map<String, Object?> params = const {}]) =>
      AppStrings.get(lang, key, params);

  final lead = f.durationLabel(
    r.leadMinutes,
    min: t('minute'),
    hour: t('hour'),
    day: t('day_word'),
  );

  if (r.kind == ReminderKind.classSession) {
    return (
      title: t('notif_class_title', {'course': r.title, 'lead': lead}),
      body: [
        if ((r.place ?? '').isNotEmpty) '${t('class_word')} ${r.place}',
      ].join(' • '),
    );
  }

  final titleKey = switch (r.kind) {
    ReminderKind.assignment => 'notif_title_assignment',
    ReminderKind.projectPhase => 'notif_title_phase',
    ReminderKind.exam => 'notif_title_exam',
    _ => 'notif_title_event',
  };
  final parts = <String>[
    if ((r.courseTitle ?? '').isNotEmpty) r.courseTitle!,
    t('notif_body_lead', {'lead': lead}),
    f.dateTime(r.dueAt),
    if ((r.place ?? '').isNotEmpty) r.place!,
  ];
  return (title: t(titleKey, {'title': r.title}), body: parts.join(' • '));
}
