import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../data/record_store.dart';
import '../format.dart';
import '../models/coffee_record.dart';
import '../widgets/rating_stars.dart';
import 'record_edit_screen.dart';

/// 記録の一覧。新しい順に、日ごとにまとめて表示する。
class RecordListScreen extends StatelessWidget {
  const RecordListScreen({super.key, required this.store});

  final RecordStore store;

  void _open(BuildContext context, [CoffeeRecord? record]) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => RecordEditScreen(store: store, record: record),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('コーヒー記録')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(context),
        icon: const Icon(Icons.add),
        label: const Text('1杯を記録'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (!store.isLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final records = store.records;
          if (records.isEmpty) {
            return const Center(
              child: Text('まだ記録がありません。\n右下のボタンから1杯目を記録しましょう。',
                  textAlign: TextAlign.center),
            );
          }

          // 日ごとにまとめる（records は新しい順）。
          final days = <DateTime, List<CoffeeRecord>>{};
          for (final r in records) {
            days.putIfAbsent(dayOf(r.drankAt), () => []).add(r);
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              for (final day in days.entries) ...[
                _DayHeader(day: day.key, cups: day.value.length),
                for (final r in day.value)
                  _RecordTile(record: r, onTap: () => _open(context, r)),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.cups});

  final DateTime day;
  final int cups;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(formatDay(day), style: theme.textTheme.titleSmall),
          ),
          Text('$cups杯', style: theme.textTheme.titleSmall),
        ],
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record, required this.onTap});

  final CoffeeRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final origins = record.isOriginUnknown
        ? '原産国不明'
        : record.origins.map(countryName).join('・');
    final details = [
      formatTime(record.drankAt),
      if (record.brewMethod != null) record.brewMethod!.label,
      if (record.place.isNotEmpty) record.place,
    ].join('　');

    return ListTile(
      onTap: onTap,
      title: Text(origins),
      subtitle: Text(
        record.memo.isEmpty ? details : '$details\n${record.memo}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      isThreeLine: record.memo.isNotEmpty,
      trailing: record.rating > 0
          ? RatingStars(rating: record.rating, size: 16)
          : null,
    );
  }
}
