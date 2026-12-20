import 'format.dart';
import 'models/coffee_record.dart';

/// 日ごとの杯数。ブレンドも1記録＝1杯と数える。
Map<DateTime, int> cupsByDay(Iterable<CoffeeRecord> records) {
  final result = <DateTime, int>{};
  for (final r in records) {
    result.update(dayOf(r.drankAt), (n) => n + 1, ifAbsent: () => 1);
  }
  return result;
}

/// 国ごとの杯数。ブレンドは「1杯 ÷ 国の数」を割り振り、不明は数えない。
Map<String, double> cupsByCountry(Iterable<CoffeeRecord> records) {
  final result = <String, double>{};
  for (final r in records) {
    if (r.isOriginUnknown) continue;
    for (final code in r.origins) {
      final share = 1 / r.origins.length;
      result.update(code, (n) => n + share, ifAbsent: () => share);
    }
  }
  return result;
}

/// 一番多く飲んだ国。記録がない、または同じ杯数で並んだときは null。
String? topCountry(Map<String, double> cups) {
  if (cups.isEmpty) return null;
  final sorted = cups.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  // 1/3 などの足し算の誤差で順位が決まらないよう、わずかな差は同じとみなす。
  if (sorted.length > 1 && sorted[0].value - sorted[1].value < 1e-6) {
    return null;
  }
  return sorted.first.key;
}

/// [first] の日から [last] の日まで（両端の日を含む）の記録。
List<CoffeeRecord> recordsBetween(
  Iterable<CoffeeRecord> records,
  DateTime first,
  DateTime last,
) {
  final start = dayOf(first);
  final end = DateTime(last.year, last.month, last.day + 1);
  return [
    for (final r in records)
      if (!r.drankAt.isBefore(start) && r.drankAt.isBefore(end)) r,
  ];
}
