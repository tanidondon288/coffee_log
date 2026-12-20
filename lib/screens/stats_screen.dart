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
                  _RatedCard(rated: rated.take(5).toList()),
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
/// 「その他」と「産地不明」を除いて、上位5位だけにも切り替えられる。
class _OriginCard extends StatefulWidget {
  const _OriginCard({required this.records});

  final List<CoffeeRecord> records;

  @override
  State<_OriginCard> createState() => _OriginCardState();
}

class _OriginCardState extends State<_OriginCard> {
  bool _topOnly = false;

  @override
  Widget build(BuildContext context) {
    const plain = TextStyle(fontSize: 12);
    const bold = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);
    final records = widget.records;
    final shares = originShares(cupsByCountry(records));
    final unknown = records.where((r) => r.isOriginUnknown).length;
    // 国ごとの行、「その他」、「産地不明」の順に並べる。
    final all = [
      for (final (i, s) in shares.indexed)
        (
          color: _color(i, shares.length),
          flag: s.code,
          label: switch (s.code) {
            final code? => countryName(code),
            null => 'その他（${s.countries}か国）',
          },
          cups: s.cups,
        ),
      if (unknown > 0)
        (
          color: AppColors.unknownSlice,
          flag: null,
          label: '産地不明',
          cups: unknown.toDouble(),
        ),
    ];
    final top = all.where((r) => r.flag != null).take(5).toList();
    // 切り替えても同じ内容になるときは、ボタンを出さない。
    final canSwitch = top.isNotEmpty && top.length < all.length;
    final topOnly = _topOnly && canSwitch;
    final rows = topOnly ? top : all;
    // 割合は、いま表示している杯数の合計を100%とする。
    final total = topOnly
        ? top.fold(0.0, (sum, r) => sum + r.cups)
        : records.length.toDouble();

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconHeading(
            'よく飲む産地',
            icon: Icons.local_cafe,
            color: AppColors.coffee,
            action: canSwitch
                ? TextButton(
                    style: TextButton.styleFrom(
                      // 見出しの文字と高さをそろえつつ、押せる範囲は下に広げる。
                      alignment: Alignment.topCenter,
                      padding: const EdgeInsets.fromLTRB(8, 2, 0, 16),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => setState(() => _topOnly = !_topOnly),
                    child: Text(_topOnly ? 'すべて表示' : '上位5位だけ'),
                  )
                : null,
          ),
          if (rows.isEmpty)
            const Text('産地を選んで記録すると出ます')
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 14),
                child: DonutChart(
                  size: 168,
                  slices: [
                    for (final r in rows) (color: r.color, value: r.cups),
                  ],
                  child: Text.rich(
                    TextSpan(
                      text: formatCups(total),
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
          for (final (i, r) in rows.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: r.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (r.flag case final code?) ...[
                    CountryFlag(code, width: 22),
                    const SizedBox(width: 8),
                  ],
                  Expanded(child: Text(r.label, style: i == 0 ? bold : plain)),
                  Text(
                    '${formatCups(r.cups)}杯',
                    style: plain.copyWith(color: AppColors.mutedText),
                  ),
                  SizedBox(
                    width: 46,
                    child: Text(
                      _percent(r.cups / total),
                      textAlign: TextAlign.end,
                      style: bold,
                    ),
                  ),
                ],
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
  const _IconHeading(
    this.text, {
    required this.icon,
    required this.color,
    this.action,
  });

  final String text;
  final IconData icon;
  final Color color;

  /// 見出しの右端に置くボタン。
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: color, size: 22),
      const SizedBox(width: 8),
      Expanded(child: _Heading(text)),
      ?action,
    ],
  );
}

/// 評価の高い産地を、国旗と星を付けて1行ずつ並べる。
class _RatedCard extends StatelessWidget {
  const _RatedCard({required this.rated});

  final List<CountryRating> rated;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _IconHeading('評価の高い産地', icon: Icons.star, color: starColor),
          if (rated.isEmpty) const Text('同じ産地に2杯以上、星を付けると出ます'),
          for (final r in rated)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  CountryFlag(r.code, width: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      countryName(r.code),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  AverageStars(r.average, size: 15),
                  const SizedBox(width: 6),
                  ExcludeSemantics(
                    child: Text(
                      r.average.toStringAsFixed(1),
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 12,
                      ),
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
