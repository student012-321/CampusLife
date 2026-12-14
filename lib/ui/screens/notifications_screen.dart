import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../logic/reminder_planner.dart';
import '../../providers/app_providers.dart';
import '../../services/notification_service.dart';
import '../widgets/common.dart';

/// Notification centre: reminders that are scheduled on the device, history
/// entries (backups ...) and the reminder settings.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final now = ref.watch(clockProvider);
    final p = context.pal;
    final f = context.fmt;
    final s = data.settings;
    final n = ref.read(appDataProvider.notifier);
    final plan = planReminders(data, now);
    final logs = [...data.activity]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    String lead(int minutes) => f.durationLabel(minutes,
        min: context.tr('minute'),
        hour: context.tr('hour'),
        day: context.tr('day_word'));

    return Scaffold(
      appBar: PageAppBar(
        title: context.tr('notifications'),
        subtitle: context.tr('n_scheduled', {'n': f.digits(plan.length)}),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('notifications_enabled'),
                      style: AppText.of(13, w: FontWeight.w700)),
                  value: s.notificationsEnabled,
                  onChanged: (v) async {
                    n.updateSettings(
                        (x) => x.copyWith(notificationsEnabled: v));
                    if (v) {
                      final ok = await ref
                          .read(notificationServiceProvider)
                          .requestPermission();
                      if (!ok && context.mounted) {
                        showSnack(context, context.tr('permission_denied'));
                      }
                    }
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('class_reminders'),
                      style: AppText.of(13, w: FontWeight.w700)),
                  subtitle: Text(context.tr('class_reminders_hint'),
                      style:
                          AppText.of(11).copyWith(color: p.onSurfaceVariant)),
                  value: s.classReminders,
                  onChanged: s.notificationsEnabled
                      ? (v) =>
                          n.updateSettings((x) => x.copyWith(classReminders: v))
                      : null,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('default_reminder'),
                      style: AppText.of(13, w: FontWeight.w700)),
                  trailing: DropdownButton<int>(
                    value: const [15, 30, 60, 180, 1440, 2880]
                            .contains(s.defaultReminderMinutes)
                        ? s.defaultReminderMinutes
                        : 60,
                    underline: const SizedBox.shrink(),
                    style: AppText.of(12, w: FontWeight.w700)
                        .copyWith(color: p.primary),
                    items: [
                      for (final m in const [15, 30, 60, 180, 1440, 2880])
                        DropdownMenuItem(value: m, child: Text(lead(m)))
                    ],
                    onChanged: s.notificationsEnabled
                        ? (v) => n.updateSettings(
                            (x) => x.copyWith(defaultReminderMinutes: v))
                        : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(title: context.tr('upcoming_reminders')),
          const SizedBox(height: 10),
          if (plan.isEmpty)
            AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.notifications_off_outlined,
                title: context.tr('no_reminders'),
                message: context.tr('no_reminders_msg'),
              ),
            )
          else
            for (final r in plan.take(20)) ...[
              AppCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    IconBox(
                        icon: _icon(r.kind), color: _color(context, r.kind)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.of(13, w: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(
                            context.tr('reminder_line', {
                              'lead': lead(r.leadMinutes),
                              'when': f.dateTime(r.dueAt),
                            }),
                            style: AppText.of(11)
                                .copyWith(color: p.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          if (logs.isNotEmpty) ...[
            const SizedBox(height: 10),
            SectionHeader(title: context.tr('history')),
            const SizedBox(height: 10),
            for (final l in logs.take(10)) ...[
              AppCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    IconBox(icon: Icons.check_circle_outline, color: p.success),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_logTitle(context, l.title),
                              style: AppText.of(13, w: FontWeight.w700)),
                          Text(
                            f.dateTime(DateTime.fromMillisecondsSinceEpoch(
                                l.createdAt)),
                            style: AppText.of(11)
                                .copyWith(color: p.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }

  /// Log titles are stored as translation keys when they come from the app.
  String _logTitle(BuildContext context, String raw) {
    final translated = context.tr(raw);
    return translated == raw ? raw : translated;
  }

  IconData _icon(ReminderKind k) => switch (k) {
        ReminderKind.classSession => Icons.menu_book_outlined,
        ReminderKind.assignment => Icons.assignment_outlined,
        ReminderKind.projectPhase => Icons.account_tree_outlined,
        ReminderKind.exam => Icons.quiz_outlined,
        ReminderKind.event => Icons.event_outlined,
      };

  Color _color(BuildContext context, ReminderKind k) {
    final p = context.pal;
    return switch (k) {
      ReminderKind.classSession => p.primary,
      ReminderKind.assignment => p.warning,
      ReminderKind.projectPhase => p.error,
      ReminderKind.exam => p.tertiary,
      ReminderKind.event => p.secondary,
    };
  }
}
