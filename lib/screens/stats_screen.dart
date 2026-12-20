import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../data/record_store.dart';
import '../map_shading.dart';
import '../models/coffee_record.dart';
import '../summary.dart';
import '../theme.dart';
import '../widgets/country_flag.dart';
import '../widgets/donut_chart.dart';
import '../widgets/panel.dart';
import '../widgets/rating_stars.dart';

/// 自分の好みがわかる統計。産地、淹れ方、月ごとの杯数の順に見せる。
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.store});

  final RecordStore store;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('わたしの好み')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final records = store.records;
          if (records.isEmpty) {
            return const Center(
              child: Text(
                'コーヒーを記録すると、\nここに好みが出てきます。',
                textAlign: TextAlign.center,
              ),
            );
          }
          final rated = ratedCountries(records);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  _OriginCard(records: records),
                  const SizedBox(height: 16),
                  _TopCard(
                    title: '評価の高い産地',
                    icon: Icons.star,
                    iconColor: starColor,
                    emptyText: '同じ産地に2杯以上、星を付けると出ます',
                    entries: [
                      for (final r in rated.take(5))
                        (r.code, '星${r.average.toStringAsFixed(1)}'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _BrewMethods(records: records),
                  const SizedBox(height: 16),
                  _Months(records: records),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// よく飲む産地の割合。丸いグラフと、その下に国ごとの杯数と割合。
class _OriginCard extends StatelessWidget {
  const _OriginCard({required this.records});

  final List<CoffeeRecord> records;

  @override
  Widget build(BuildContext context) {
    const plain = TextStyle(fontSize: 12);
    const bold = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);
    final shares = originShares(cupsByCountry(records));
    final known = records.where((r) => !r.isOriginUnknown).length;
    final unknown = records.length - known;

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _IconHeading(
            'よく飲む産地',
            icon: Icons.local_cafe,
            color: AppColors.coffee,
          ),
          if (shares.isEmpty)
            const Text('産地を選んで記録すると出ます')
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 14),
                child: DonutChart(
                  size: 168,
                  slices: [
                    for (final (i, s) in shares.indexed)
                      (color: _color(i, shares.length), value: s.cups),
                  ],
                  child: Text.rich(
                    TextSpan(
                      text: '$known',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                      ),
                      children: const [
                        TextSpan(text: ' 杯', style: TextStyle(fontSize: 15)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          for (final (i, s) in shares.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: _color(i, shares.length),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (s.code case final code?) ...[
                    CountryFlag(code, width: 22),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(switch (s.code) {
                      final code? => countryName(code),
                      null => 'その他（${s.countries}か国）',
                    }, style: i == 0 ? bold : plain),
                  ),
                  Text(
                    '${formatCups(s.cups)}杯',
                    style: plain.copyWith(color: AppColors.mutedText),
                  ),
                  SizedBox(
                    width: 46,
                    child: Text(
                      _percent(s.cups / known),
                      textAlign: TextAlign.end,
                      style: bold,
                    ),
                  ),
                ],
              ),
            ),
          if (unknown > 0 && shares.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '産地不明の$unknown杯は入れていません',
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 3か国だけのときは、1番目と3番目が隣り合うので、見分けやすい色に替える。
  static Color _color(int index, int count) {
    if (index >= AppColors.slices.length) return AppColors.otherSlice;
    return AppColors.slices[count == 3 && index == 2 ? 3 : index];
  }

  static String _percent(double share) =>
      share < 0.005 ? '1%未満' : '${(share * 100).round()}%';
}

/// 絵の付いた見出し。
class _IconHeading extends StatelessWidget {
  const _IconHeading(this.text, {required this.icon, required this.color});

  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: color, size: 22),
      const SizedBox(width: 8),
      Expanded(child: _Heading(text)),
    ],
  );
}

/// 上位5か国を、国旗を付けて1行ずつ並べる。1位は大きく見せる。
class _TopCard extends StatelessWidget {
  const _TopCard({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.emptyText,
    required this.entries,
  });

  final String title;
  final IconData icon;
  final Color iconColor;
  final String emptyText;

  /// 国のコードと、その値。
  final List<(String, String)> entries;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconHeading(title, icon: icon, color: iconColor),
          if (entries.isEmpty) Text(emptyText),
          for (final (i, e) in entries.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  // 国の名前の始まりをそろえる。
                  SizedBox(
                    width: 42,
                    child: Center(
                      child: CountryFlag(e.$1, width: i == 0 ? 42 : 30),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      countryName(e.$1),
                      style: i == 0 ? _first : null,
                    ),
                  ),
                  Text(
                    e.$2,
                    style: i == 0
                        ? _first
                        : const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static const _first = TextStyle(fontSize: 20, fontWeight: FontWeight.bold);
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.bold),
    ),
  );
}

/// 淹れ方ごとの杯数。
class _BrewMethods extends StatelessWidget {
  const _BrewMethods({required this.records});

  final List<CoffeeRecord> records;

  @override
  Widget build(BuildContext context) {
    final methods = cupsByBrewMethod(records);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Heading('淹れ方'),
          if (methods.isEmpty) const Text('淹れ方を選んで記録すると出ます'),
          for (final m in methods)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(m.key.label)),
                      Text(
                        '${m.value}杯',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: m.value / methods.first.value,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                      color: AppColors.coffee,
                      backgroundColor: AppColors.cupLevels.first,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 直近6か月の杯数の棒グラフ。
class _Months extends StatelessWidget {
  const _Months({required this.records});

  final List<CoffeeRecord> records;

  static const _barArea = 72.0;

  @override
  Widget build(BuildContext context) {
    final months = cupsByMonth(records, DateTime.now());
    final most = months.fold(0, (n, m) => m.value > n ? m.value : n);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Heading('月ごとの杯数'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final m in months)
                Expanded(
                  child: Semantics(
                    label: '${m.key.month}月 ${m.value}杯',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        Text(
                          '${m.value}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 22,
                          height: most == 0 ? 0 : _barArea * m.value / most,
                          decoration: const BoxDecoration(
                            color: AppColors.coffee,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                        Container(height: 1, color: AppColors.line),
                        const SizedBox(height: 4),
                        Text(
                          '${m.key.month}月',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
