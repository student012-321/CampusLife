import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/bottom_nav.dart';
import 'calendar_screen.dart';
import 'courses_screen.dart';
import 'dashboard_screen.dart';
import 'profile_screen.dart';
import 'timetable_screen.dart';

/// Index of the selected bottom navigation tab (shared so that screens can
/// switch tabs, e.g. "Full schedule" on the dashboard).
class TabIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void select(int i) => state = i;
}

final tabIndexProvider =
    NotifierProvider<TabIndexNotifier, int>(TabIndexNotifier.new);

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(tabIndexProvider);
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(tabIndexProvider.notifier).select(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: index,
          children: const [
            DashboardScreen(),
            TimetableScreen(),
            CoursesScreen(),
            CalendarScreen(),
            ProfileScreen(),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          index: index,
          onChanged: ref.read(tabIndexProvider.notifier).select,
        ),
      ),
    );
  }
}
