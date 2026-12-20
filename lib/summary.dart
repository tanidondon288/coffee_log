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

/// 産地の割合の1つ分。[code] が null なら、残りの [countries] か国をまとめたもの。
typedef OriginShare = ({String? code, int countries, double cups});

/// 多い順に [top] か国と、残りをまとめた「その他」。残りが1か国だけならその国を出す。
List<OriginShare> originShares(Map<String, double> cups, {int top = 5}) {
  final sorted = cups.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final named = sorted.length == top + 1 ? top + 1 : top;
  final rest = sorted.skip(named);
  return [
    for (final e in sorted.take(named))
      (code: e.key, countries: 1, cups: e.value),
    if (rest.isNotEmpty)
      (
        code: null,
        countries: rest.length,
        cups: rest.fold(0.0, (sum, e) => sum + e.value),
      ),
  ];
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

/// 国ごとの平均評価。
typedef CountryRating = ({String code, double average, int cups});

/// 評価の高い順に並べた国。評価を付けた杯が [minCups] 杯以上の国だけ。
/// ブレンドの評価は、使われているどの国にも同じ1杯分として数える。
List<CountryRating> ratedCountries(
  Iterable<CoffeeRecord> records, {
  int minCups = 2,
}) {
  final ratings = <String, List<int>>{};
  for (final r in records) {
    if (r.isOriginUnknown || r.rating == 0) continue;
    for (final code in r.origins) {
      ratings.putIfAbsent(code, () => []).add(r.rating);
    }
  }
  return [
    for (final e in ratings.entries)
      if (e.value.length >= minCups)
        (
          code: e.key,
          average: e.value.reduce((a, b) => a + b) / e.value.length,
          cups: e.value.length,
        ),
  ]..sort((a, b) {
    final byAverage = b.average.compareTo(a.average);
    return byAverage != 0 ? byAverage : b.cups.compareTo(a.cups);
  });
}

/// 淹れ方ごとの杯数を多い順に。選んでいない記録は数えない。
List<MapEntry<BrewMethod, int>> cupsByBrewMethod(
  Iterable<CoffeeRecord> records,
) {
  final result = <BrewMethod, int>{};
  for (final r in records) {
    final method = r.brewMethod;
    if (method == null) continue;
    result.update(method, (n) => n + 1, ifAbsent: () => 1);
  }
  return result.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

/// [now] の月までの [count] か月分の杯数を、古い月から順に。
List<MapEntry<DateTime, int>> cupsByMonth(
  Iterable<CoffeeRecord> records,
  DateTime now, {
  int count = 6,
}) => [
  for (var i = count - 1; i >= 0; i--)
    MapEntry(
      DateTime(now.year, now.month - i),
      recordsBetween(
        records,
        DateTime(now.year, now.month - i),
        DateTime(now.year, now.month - i + 1, 0),
      ).length,
    ),
];
