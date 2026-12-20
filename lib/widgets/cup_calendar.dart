import 'package:flutter/material.dart';

import '../format.dart';
import '../theme.dart';

/// 1か月のカレンダー。杯数が多い日ほど色が濃い。
/// マスの中の数字は、日付と杯数を切り替えられる。
class CupCalendar extends StatefulWidget {
  const CupCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.cups,
    required this.onDayTap,
    required this.onMonthChanged,
  });

  /// 表示する月の1日。
  final DateTime month;
  final DateTime today;
  final Map<DateTime, int> cups;
  final ValueChanged<DateTime> onDayTap;
  final ValueChanged<DateTime> onMonthChanged;

  @override
  State<CupCalendar> createState() => _CupCalendarState();
}

class _CupCalendarState extends State<CupCalendar> {
  bool _showCups = false;

  @override
  Widget build(BuildContext context) {
    final month = widget.month;
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall!.copyWith(
      color: AppColors.mutedText,
    );
    final blanks = month.weekday % 7; // 日曜始まり
    final dayCount = DateTime(month.year, month.month + 1, 0).day;
    final weeks = ((blanks + dayCount) / 7).ceil();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${month.year}年${month.month}月',
                style: theme.textTheme.titleMedium!.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _showCups = !_showCups),
              child: Text(_showCups ? '日付を表示' : '杯数を表示'),
            ),
            IconButton(
              tooltip: '前の月',
              icon: const Icon(Icons.chevron_left),
              onPressed: () =>
                  widget.onMonthChanged(DateTime(month.year, month.month - 1)),
            ),
            IconButton(
              tooltip: '次の月',
              icon: const Icon(Icons.chevron_right),
              onPressed: () =>
                  widget.onMonthChanged(DateTime(month.year, month.month + 1)),
            ),
          ],
        ),
        Row(
          children: [
            for (final w in const ['日', '月', '火', '水', '木', '金', '土'])
              Expanded(
                child: Center(child: Text(w, style: small)),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var week = 0; week < weeks; week++)
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(child: _dayCell(week * 7 + i - blanks + 1, dayCount)),
            ],
          ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            for (var n = 1; n <= 3; n++) ...[
              const SizedBox(width: 12),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: AppColors.cupLevels[n],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 4),
              Text(n == 3 ? '3杯以上' : '$n杯', style: small),
            ],
          ],
        ),
      ],
    );
  }

  Widget _dayCell(int day, int dayCount) {
    if (day < 1 || day > dayCount) return const SizedBox(height: 44);
    final date = DateTime(widget.month.year, widget.month.month, day);
    final count = widget.cups[date] ?? 0;
    final level = count.clamp(0, 3);
    final isToday = date == widget.today;

    return Semantics(
      button: count > 0,
      label: '${formatDay(date)} $count杯',
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('day-$day'),
        behavior: HitTestBehavior.opaque,
        onTap: count > 0 ? () => widget.onDayTap(date) : null,
        child: Container(
          height: 40,
          margin: const EdgeInsets.all(2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.cupLevels[level],
            borderRadius: BorderRadius.circular(12),
            border: isToday
                ? Border.all(color: AppColors.forest, width: 2.5)
                : null,
          ),
          child: Text(
            !_showCups
                ? '$day'
                : count > 0
                ? '$count'
                : '',
            style: TextStyle(
              fontSize: _showCups ? 17 : 13,
              fontWeight: count > 0 || isToday ? FontWeight.bold : null,
              color: level == 3
                  ? Colors.white
                  : count > 0
                  ? AppColors.espresso
                  : AppColors.mutedText,
            ),
          ),
        ),
      ),
    );
  }
}
