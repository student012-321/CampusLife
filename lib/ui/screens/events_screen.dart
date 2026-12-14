import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/exam_event.dart';
import '../../providers/app_providers.dart';
import '../sheets/exam_event_sheets.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

/// Personal + university events (overview section 5).
class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  EventCategory? _category;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final now = ref.watch(clockProvider);
    final f = context.fmt;

    var events = [...data.events];
    if (_category != null) {
      events = events.where((e) => e.category == _category).toList();
    }
    events.sort((a, b) => a.eventDate.compareTo(b.eventDate));
    final upcoming = events
        .where((e) =>
            !DateTime.fromMillisecondsSinceEpoch(e.eventDate).isBefore(now))
        .toList();
    final past = events
        .where((e) =>
            DateTime.fromMillisecondsSinceEpoch(e.eventDate).isBefore(now))
        .toList()
        .reversed
        .toList();

    return Scaffold(
      appBar: PageAppBar(
        title: context.tr('events'),
        subtitle: context.tr('n_events', {'n': f.digits(data.events.length)}),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => showEventSheet(context),
        icon: const Icon(Icons.add),
        label: Text(context.tr('add_event')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterPill(
                  label: context.tr('filter_all'),
                  selected: _category == null,
                  onTap: () => setState(() => _category = null),
                ),
                for (final c in EventCategory.values) ...[
                  const SizedBox(width: 8),
                  FilterPill(
                    label: context.tr('cat_${c.name}'),
                    selected: _category == c,
                    onTap: () =>
                        setState(() => _category = _category == c ? null : c),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (events.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.event_outlined,
                title: context.tr('empty_events_title'),
                message: context.tr('empty_events_msg'),
                actionLabel: context.tr('add_event'),
                onAction: () => showEventSheet(context),
              ),
            ),
          if (upcoming.isNotEmpty) ...[
            SectionHeader(title: context.tr('upcoming')),
            const SizedBox(height: 10),
            for (final e in upcoming) ...[
              EventTile(
                  event: e, onTap: () => showEventSheet(context, existing: e)),
              const SizedBox(height: 10),
            ],
          ],
          if (past.isNotEmpty) ...[
            const SizedBox(height: 8),
            SectionHeader(title: context.tr('past')),
            const SizedBox(height: 10),
            for (final e in past) ...[
              Opacity(
                opacity: 0.65,
                child: EventTile(
                    event: e,
                    onTap: () => showEventSheet(context, existing: e)),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}
