import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'common.dart';

class NavItemData {
  const NavItemData(this.labelKey, this.icon, this.activeIcon);
  final String labelKey;
  final IconData icon;
  final IconData activeIcon;
}

/// Bottom navigation exactly as designed: 72px high surface, 1px top border,
/// active tab = rounded primaryContainer pill with the primary colour.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const items = [
    NavItemData('nav_home', Icons.home_outlined, Icons.home_outlined),
    NavItemData('nav_timetable', Icons.calendar_today_outlined,
        Icons.calendar_today_outlined),
    NavItemData('nav_courses', Icons.book_outlined, Icons.book_outlined),
    NavItemData('nav_calendar', Icons.calendar_month_outlined,
        Icons.calendar_month_rounded),
    NavItemData('nav_profile', Icons.person_outline_rounded,
        Icons.person_outline_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Material(
      color: p.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 72,
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _Tab(
                      data: items[i],
                      selected: i == index,
                      onTap: () => onChanged(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.data, required this.selected, required this.onTap});
  final NavItemData data;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final color = selected ? p.onPrimaryContainer : p.onSurfaceVariant;
    return Semantics(
      selected: selected,
      button: true,
      label: context.tr(data.labelKey),
      child: Center(
        child: Material(
          color: selected ? p.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.md),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 58,
              width: 76,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(selected ? data.activeIcon : data.icon,
                      size: 22, color: color),
                  const SizedBox(height: 3),
                  Text(
                    context.tr(data.labelKey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.of(10,
                            w: selected ? FontWeight.w700 : FontWeight.w500)
                        .copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
