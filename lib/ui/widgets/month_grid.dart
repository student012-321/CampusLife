import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/calendar_system.dart';
import 'common.dart';

/// Month grid for either calendar system. [weekStart] uses the persian
/// numbering (1 = Saturday). The caller decides how each day looks.
class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.year,
    required this.month,
    required this.weekStart,
    required this.dayBuilder,
    this.rowHeight = 46,
  });

  final int year;
  final int month;
  final int weekStart;
  final double rowHeight;

  /// Builds the cell of one day.
  final Widget Function(BuildContext context, DateTime day) dayBuilder;

  @override
  Widget build(BuildContext context) {
    final cal = context.fmt.cal;
    final p = context.pal;
    final first = cal.dateOf(year, month, 1);
    final total = cal.daysInMonth(year, month);
    final offset = (persianWeekday(first) - weekStart + 7) % 7;
    final rows = ((offset + total) / 7).ceil();
    final f = context.fmt;

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Text(
                    f.weekdayShort(((weekStart - 1 + i) % 7) + 1),
                    style: AppText.of(11, w: FontWeight.w700)
                        .copyWith(color: p.onSurfaceVariant),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var r = 0; r < rows; r++)
          SizedBox(
            height: rowHeight,
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: Builder(builder: (ctx) {
                      final day = r * 7 + c - offset + 1;
                      if (day < 1 || day > total)
                        return const SizedBox.shrink();
                      return dayBuilder(ctx, cal.dateOf(year, month, day));
                    }),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
