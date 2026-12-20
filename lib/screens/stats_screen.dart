import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../data/record_store.dart';
import '../map_shading.dart';
import '../models/coffee_record.dart';
import '../summary.dart';
import '../theme.dart';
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _TopCard(
                          title: 'よく飲む産地',
                          icon: Icons.local_cafe,
                          iconColor: AppColors.coffee,
                          emptyText: '産地を選んで記録すると出ます',
                          entries: [
                            for (final e in favorites.take(3))
                              (countryName(e.key), '${formatCups(e.value)}杯'),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _TopCard(
                          title: '評価の高い産地',
                          icon: Icons.star,
                          iconColor: starColor,
                          emptyText: '同じ産地に2杯以上、星を付けると出ます',
                          entries: [
                            for (final r in rated.take(3))
                              (
                                countryName(r.code),
                                '星${r.average.toStringAsFixed(1)}',
                              ),
                          ],
                        ),
                      ),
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

/// 1位を大きく、2位と3位を小さく見せる。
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

  /// 国の名前と、その値。
  final List<(String, String)> entries;

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(color: AppColors.mutedText, fontSize: 13);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 8),
          Text(title, style: muted),
          const SizedBox(height: 4),
          if (entries.isEmpty)
            Text(emptyText, style: const TextStyle(fontSize: 14))
          else ...[
            Text(
              entries.first.$1,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            Text(
              entries.first.$2,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            for (final (i, e) in entries.indexed.skip(1))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text('${i + 1}位 ${e.$1}', style: muted)),
                    const SizedBox(width: 4),
                    Text(e.$2, style: muted),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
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
