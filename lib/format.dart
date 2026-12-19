const _weekdays = ['月', '火', '水', '木', '金', '土', '日'];

String _two(int n) => n.toString().padLeft(2, '0');

/// 例：2026年12月19日（土）
String formatDay(DateTime d) =>
    '${d.year}年${d.month}月${d.day}日（${_weekdays[d.weekday - 1]}）';

/// 例：9:05
String formatTime(DateTime d) => '${d.hour}:${_two(d.minute)}';

/// 年月日だけにした日時。日ごとにまとめるときに使う。
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
