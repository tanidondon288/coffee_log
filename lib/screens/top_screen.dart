import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../data/record_store.dart';
import '../format.dart';
import '../models/coffee_record.dart';
import '../summary.dart';
import '../theme.dart';
import '../widgets/coffee_cup.dart';
import '../widgets/cup_calendar.dart';
import '../widgets/record_tile.dart';
import 'record_edit_screen.dart';
import 'record_list_screen.dart';

/// 最初に開く画面。今月の杯数、カレンダー、これまでの合計を見せる。
/// 過去の記録は、日付か「すべての記録」をタップすると見られる。
class TopScreen extends StatefulWidget {
  const TopScreen({super.key, required this.store});

  final RecordStore store;

  @override
  State<TopScreen> createState() => _TopScreenState();
}

class _TopScreenState extends State<TopScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  void _edit([CoffeeRecord? record]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RecordEditScreen(store: widget.store, record: record),
      ),
    );
  }

  void _showDay(DateTime day) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7,
        ),
        child: ListenableBuilder(
          listenable: widget.store,
          builder: (context, _) {
            final records = [
              for (final r in widget.store.records)
                if (dayOf(r.drankAt) == day) r,
            ];
            return ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    '${formatDay(day)}　${records.length}杯',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final r in records)
                  RecordTile(
                    record: r,
                    images: widget.store.images,
                    onTap: () => _edit(r),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: const Text('1杯を記録'),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.store,
          builder: (context, _) {
            if (!widget.store.isLoaded) {
              return const Center(child: CircularProgressIndicator());
            }
            final records = widget.store.records;
            final now = DateTime.now();
            final today = dayOf(now);
            final byDay = cupsByDay(records);
            final monthCups = records
                .where(
                  (r) =>
                      r.drankAt.year == now.year &&
                      r.drankAt.month == now.month,
                )
                .length;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: [
                    _MonthBanner(
                      today: today,
                      monthCups: monthCups,
                      todayCups: byDay[today] ?? 0,
                    ),
                    const SizedBox(height: 16),
                    _Panel(
                      child: CupCalendar(
                        month: _month,
                        today: today,
                        cups: byDay,
                        onDayTap: _showDay,
                        onMonthChanged: (m) => setState(() => _month = m),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _Totals(records: records),
                    const SizedBox(height: 8),
                    if (records.isNotEmpty)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  RecordListScreen(store: widget.store),
                            ),
                          ),
                          icon: const Icon(Icons.history, size: 18),
                          label: const Text('すべての記録'),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 今月の杯数を大きく見せる、いちばん上の帯。
class _MonthBanner extends StatelessWidget {
  const _MonthBanner({
    required this.today,
    required this.monthCups,
    required this.todayCups,
  });

  final DateTime today;
  final int monthCups;
  final int todayCups;

  @override
  Widget build(BuildContext context) {
    const soft = Color(0xFFE3D3BF);
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 22, 16, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.espresso, AppColors.roast],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDay(today),
                  style: const TextStyle(color: soft, fontSize: 13),
                ),
                const SizedBox(height: 14),
                const Text(
                  '今月のコーヒー',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text.rich(
                  TextSpan(
                    text: '$monthCups',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 60,
                      height: 1.15,
                      fontWeight: FontWeight.bold,
                    ),
                    children: const [
                      TextSpan(text: ' 杯', style: TextStyle(fontSize: 20)),
                    ],
                  ),
                ),
                Text(
                  todayCups == 0 ? '今日はまだ飲んでいません' : '今日は$todayCups杯',
                  style: const TextStyle(color: soft, fontSize: 13),
                ),
              ],
            ),
          ),
          CoffeeCup(cups: todayCups),
        ],
      ),
    );
  }
}

/// これまでの合計。
class _Totals extends StatelessWidget {
  const _Totals({required this.records});

  final List<CoffeeRecord> records;

  @override
  Widget build(BuildContext context) {
    final countries = cupsByCountry(records);
    final top = topCountry(countries);
    final theme = Theme.of(context);

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: AppColors.mutedText)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.titleMedium!.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'これまで',
            style: theme.textTheme.titleMedium!.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          row('飲んだコーヒー', '${records.length}杯'),
          row('出会った産地', '${countries.length}か国'),
          if (top != null) row('いちばん飲んだ産地', countryName(top)),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}
