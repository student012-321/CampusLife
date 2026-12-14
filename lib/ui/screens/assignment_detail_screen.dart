import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../logic/status.dart';
import '../../providers/app_providers.dart';
import '../sheets/work_sheets.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

/// Full details of one assignment: checklist, deadlines and extension history.
class AssignmentDetailScreen extends ConsumerWidget {
  const AssignmentDetailScreen({super.key, required this.assignmentId});
  final int assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final now = ref.watch(clockProvider);
    final a = data.assignmentById(assignmentId);
    if (a == null) {
      return Scaffold(
        appBar: PageAppBar(title: context.tr('assignment')),
        body:
            EmptyState(icon: Icons.search_off, title: context.tr('not_found')),
      );
    }
    final p = context.pal;
    final f = context.fmt;
    final n = ref.read(appDataProvider.notifier);
    final course = data.courseById(a.courseId);
    final items = data.checklistOf(a.id);
    final history = data.extensionsOf(a.id);
    final status = assignmentStatus(a, items, now);
    final original = DateTime.fromMillisecondsSinceEpoch(a.originalDeadline);
    final current = DateTime.fromMillisecondsSinceEpoch(a.effectiveDeadline);

    return Scaffold(
      appBar: PageAppBar(
        title: a.title,
        subtitle: course?.title,
        actions: [
          IconSquare(
            icon: Icons.edit_outlined,
            tooltip: context.tr('edit'),
            onTap: () => showAssignmentSheet(context, existing: a),
          ),
          const SizedBox(width: 8),
          IconSquare(
            icon: Icons.delete_outline,
            color: p.error,
            tooltip: context.tr('delete'),
            onTap: () async {
              final ok = await confirmDialog(
                context,
                title: context.tr('delete_assignment'),
                message: context.tr('delete_assignment_msg'),
                confirmLabel: context.tr('delete'),
                destructive: true,
              );
              if (ok && context.mounted) {
                n.deleteAssignment(a.id);
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusBadge(status: status),
                    const SizedBox(width: 8),
                    Text(
                      dueLabel(context, current, now, completed: a.isCompleted),
                      style: AppText.of(11, w: FontWeight.w700)
                          .copyWith(color: p.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                InfoRow(
                    icon: Icons.flag_outlined,
                    label: context.tr('official_deadline'),
                    value: f.dateTime(original)),
                if (a.extendedDeadline != null)
                  InfoRow(
                      icon: Icons.update,
                      label: context.tr('extended_deadline'),
                      value: f.dateTime(current)),
                if ((a.description ?? '').isNotEmpty) ...[
                  const Divider(height: 18),
                  Text(a.description!, style: AppText.of(12)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: a.isCompleted
                      ? FilledButton.styleFrom(
                          backgroundColor: p.success,
                          foregroundColor: Colors.white)
                      : null,
                  onPressed: () {
                    n.toggleAssignmentCompleted(a.id);
                    showSnack(
                        context,
                        context.tr(
                            a.isCompleted ? 'marked_not_done' : 'marked_done'));
                  },
                  icon: Icon(a.isCompleted
                      ? Icons.check_circle
                      : Icons.check_circle_outline),
                  label: Text(context
                      .tr(a.isCompleted ? 'completed_tap_undo' : 'mark_done')),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: a.isCompleted
                    ? null
                    : () => showExtendDeadlineSheet(context, a),
                icon: const Icon(Icons.update, size: 18),
                label: Text(context.tr('extend_deadline')),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: context.tr('checklist'),
            actionLabel: context.tr('add_item'),
            onAction: () async {
              final t = await askText(context,
                  title: context.tr('add_item'),
                  hint: context.tr('checklist_hint'));
              if (t != null && t.isNotEmpty) n.addChecklistItem(a.id, t);
            },
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.checklist,
                title: context.tr('empty_checklist'),
              ),
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final c in items)
                    Dismissible(
                      key: ValueKey('chk_${c.id}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: p.error.o(0.15),
                        alignment: AlignmentDirectional.centerEnd,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Icon(Icons.delete_outline, color: p.error),
                      ),
                      onDismissed: (_) => n.deleteChecklistItem(c.id),
                      child: CheckboxListTile(
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: c.isDone,
                        onChanged: (_) => n.toggleChecklistItem(c.id),
                        title: Text(
                          c.title,
                          style: AppText.of(13).copyWith(
                            decoration:
                                c.isDone ? TextDecoration.lineThrough : null,
                            color: c.isDone ? p.onSurfaceVariant : p.onSurface,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(context.tr('swipe_to_delete'),
                  style: AppText.of(10).copyWith(color: p.onSurfaceVariant)),
            ),
          if (history.isNotEmpty) ...[
            const SizedBox(height: 18),
            SectionHeader(title: context.tr('extension_history')),
            const SizedBox(height: 8),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final h in history)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.update, size: 16, color: p.warning),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${f.dateTime(DateTime.fromMillisecondsSinceEpoch(h.previousDeadline))}  →  ${f.dateTime(DateTime.fromMillisecondsSinceEpoch(h.newDeadline))}',
                                  style: AppText.of(12, w: FontWeight.w700),
                                ),
                                if ((h.reason ?? '').isNotEmpty)
                                  Text(h.reason!,
                                      style: AppText.of(11)
                                          .copyWith(color: p.onSurfaceVariant)),
                                Text(
                                  f.date(DateTime.fromMillisecondsSinceEpoch(
                                      h.createdAt)),
                                  style: AppText.of(10)
                                      .copyWith(color: p.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
