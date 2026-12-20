import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../data/record_store.dart';
import '../map_shading.dart';
import '../models/coffee_record.dart';
import '../summary.dart';
import '../theme.dart';
import '../widgets/country_flag.dart';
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
          final favorites = cupsByCountry(records).entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final rated = ratedCountries(records);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  _TopCard(
                    title: 'よく飲む産地',
                    icon: Icons.local_cafe,
                    iconColor: AppColors.coffee,
                    emptyText: '産地を選んで記録すると出ます',
                    entries: [
                      for (final e in favorites.take(3))
                        (e.key, '${formatCups(e.value)}杯'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _TopCard(
                    title: '評価の高い産地',
                    icon: Icons.star,
                    iconColor: starColor,
                    emptyText: '同じ産地に2杯以上、星を付けると出ます',
                    entries: [
                      for (final r in rated.take(3))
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

/// 上位3か国を、国旗を付けて1行ずつ並べる。1位は大きく見せる。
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(width: 8),
              Expanded(child: _Heading(title)),
            ],
          ),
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
