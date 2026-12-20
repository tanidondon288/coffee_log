import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../data/record_store.dart';
import '../map_shading.dart';
import '../models/coffee_record.dart';
import '../summary.dart';
import '../theme.dart';
import '../widgets/coffee_map.dart';

enum _Period { all, year, month, custom }

/// 世界地図。選んだ期間に飲んだ杯数が多い国ほど濃く塗る。
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.store});

  final RecordStore store;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  _Period _period = _Period.all;
  DateTimeRange? _range;
  String? _selected;
  bool _useFlags = true;

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now.add(const Duration(days: 365)),
      currentDate: now,
      initialDateRange: _range,
      saveText: '決定',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _range = picked;
      _period = _Period.custom;
    });
  }

  List<CoffeeRecord> _recordsInPeriod() {
    final records = widget.store.records;
    final now = DateTime.now();
    return switch (_period) {
      _Period.all => records,
      _Period.year => recordsBetween(
        records,
        DateTime(now.year),
        DateTime(now.year, 12, 31),
      ),
      _Period.month => recordsBetween(
        records,
        DateTime(now.year, now.month),
        DateTime(now.year, now.month + 1, 0),
      ),
      _Period.custom => recordsBetween(records, _range!.start, _range!.end),
    };
  }

  String get _rangeLabel {
    final r = _range;
    if (r == null) return '期間を選ぶ';
    String day(DateTime d) => '${d.year}/${d.month}/${d.day}';
    return '${day(r.start)}〜${day(r.end)}';
  }

  /// 国を選ぶ。同じ国をもう一度、または産地以外を選ぶと解除する。
  void _select(String? code) {
    setState(() {
      _selected = code == _selected || !coffeeCountries.containsKey(code)
          ? null
          : code;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('コーヒーマップ'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _useFlags = !_useFlags),
            child: Text(_useFlags ? '茶色で表示' : '国旗で表示'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final records = _recordsInPeriod();
          final cups = cupsByCountry(records);
          final unknown = records.where((r) => r.isOriginUnknown).length;
          final shades = shadeMap(cups);
          final ranking = cups.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                children: [
                  _periodChips(),
                  _map(cups),
                  _caption(context, cups, records.length),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        for (final e in ranking)
                          _CountryRow(
                            name: countryName(e.key),
                            flag: _useFlags ? flagAsset(e.key) : null,
                            cups: e.value,
                            share: e.value / ranking.first.value,
                            color: shades[e.key]!,
                            selected: e.key == _selected,
                            onTap: () => _select(e.key),
                          ),
                        if (unknown > 0)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              'ほかに、産地不明が$unknown杯あります',
                              style: const TextStyle(
                                color: AppColors.mutedText,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _periodChips() {
    Widget chip(String label, _Period period) => ChoiceChip(
      label: Text(label),
      showCheckmark: false,
      selected: _period == period,
      onSelected: (_) => period == _Period.custom
          ? _pickRange()
          : setState(() => _period = period),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            chip('全期間', _Period.all),
            chip('今年', _Period.year),
            chip('今月', _Period.month),
            chip(_rangeLabel, _Period.custom),
          ],
        ),
      ),
    );
  }

  Widget _map(Map<String, double> cups) {
    final most = cups.values.fold(0.0, (a, b) => a > b ? a : b);
    return LayoutBuilder(
      builder: (context, constraints) {
        // 地図の縦横比は 2000:857。画面の高さの4割までにおさめる。
        final limit = MediaQuery.sizeOf(context).height * 0.4;
        final height = (constraints.maxWidth * 857 / 2000).clamp(0.0, limit);
        return SizedBox(
          height: height + 24,
          child: ClipRect(
            child: InteractiveViewer(
              maxScale: 12,
              child: Center(
                child: SizedBox(
                  width: height * 2000 / 857,
                  height: height,
                  child: CoffeeMap(
                    shares: {
                      for (final e in cups.entries) e.key: e.value / most,
                    },
                    useFlags: _useFlags,
                    selected: _selected,
                    onTap: _select,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _caption(BuildContext context, Map<String, double> cups, int total) {
    final selected = _selected;
    final text = selected != null
        ? '${countryName(selected)}　${formatCups(cups[selected] ?? 0)}杯'
        : total == 0
        ? 'この期間の記録はありません'
        : '$total杯・${cups.length}か国';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// 国ごとの杯数の行。
class _CountryRow extends StatelessWidget {
  const _CountryRow({
    required this.name,
    required this.flag,
    required this.cups,
    required this.share,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;

  /// 名前の横に出す国旗。出さないときは null。
  final String? flag;
  final double cups;

  /// いちばん多い国を 1 としたときの割合。
  final double share;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                if (flag case final flag?) ...[
                  DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Image.asset(
                      flag,
                      width: 27,
                      height: 18,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    name,
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.bold : null,
                    ),
                  ),
                ),
                Text(
                  '${formatCups(cups)}杯',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: share,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: selected ? AppColors.forest : color,
              backgroundColor: AppColors.line,
            ),
          ],
        ),
      ),
    );
  }
}
