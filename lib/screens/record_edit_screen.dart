import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../data/record_store.dart';
import '../format.dart';
import '../models/coffee_record.dart';
import '../widgets/rating_stars.dart';

/// 1杯の記録を新しく作る、または直す画面。
class RecordEditScreen extends StatefulWidget {
  const RecordEditScreen({super.key, required this.store, this.record});

  final RecordStore store;

  /// 直す記録。null なら新しい記録。
  final CoffeeRecord? record;

  @override
  State<RecordEditScreen> createState() => _RecordEditScreenState();
}

class _RecordEditScreenState extends State<RecordEditScreen> {
  late DateTime _drankAt;
  late Set<String> _origins;
  late int _rating;
  BrewMethod? _brewMethod;
  late final TextEditingController _place;
  late final TextEditingController _memo;

  bool get _isNew => widget.record == null;

  @override
  void initState() {
    super.initState();
    final r = widget.record;
    _drankAt = r?.drankAt ?? DateTime.now();
    _origins = {...?r?.origins};
    _rating = r?.rating ?? 0;
    _brewMethod = r?.brewMethod;
    _place = TextEditingController(text: r?.place ?? '');
    _memo = TextEditingController(text: r?.memo ?? '');
  }

  @override
  void dispose() {
    _place.dispose();
    _memo.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _drankAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      _drankAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _drankAt.hour,
        _drankAt.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_drankAt),
    );
    if (picked == null) return;
    setState(() {
      _drankAt = DateTime(
        _drankAt.year,
        _drankAt.month,
        _drankAt.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _toggleOrigin(String code, bool selected) {
    setState(() {
      if (!selected) {
        _origins.remove(code);
      } else if (code == unknownOrigin) {
        _origins = {unknownOrigin};
      } else {
        _origins
          ..remove(unknownOrigin)
          ..add(code);
      }
    });
  }

  void _save() {
    if (_origins.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('原産国を選んでください（わからなければ「不明」）')));
      return;
    }
    final record = CoffeeRecord(
      id: widget.record?.id ?? widget.store.newId(),
      drankAt: _drankAt,
      // 国の並びは一覧の順にそろえる。
      origins: [
        if (_origins.contains(unknownOrigin)) unknownOrigin,
        for (final code in coffeeCountries.keys)
          if (_origins.contains(code)) code,
      ],
      rating: _rating,
      brewMethod: _brewMethod,
      place: _place.text.trim(),
      memo: _memo.text.trim(),
    );
    if (_isNew) {
      widget.store.add(record);
    } else {
      widget.store.update(record);
    }
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('この記録を削除しますか？'),
        content: const Text('削除すると元に戻せません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('やめる'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('削除'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    widget.store.delete(widget.record!.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? '1杯を記録' : '記録を直す'),
        actions: [
          if (!_isNew)
            IconButton(
              tooltip: '削除',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(onPressed: _save, child: const Text('保存')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          heading('日時'),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(formatDay(_drankAt)),
              ),
              OutlinedButton.icon(
                onPressed: _pickTime,
                icon: const Icon(Icons.schedule, size: 18),
                label: Text(formatTime(_drankAt)),
              ),
            ],
          ),
          heading('評価'),
          RatingStars(
            rating: _rating,
            size: 32,
            onChanged: (v) => setState(() => _rating = v),
          ),
          heading('原産国（ブレンドは複数選択）'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              FilterChip(
                label: const Text('不明'),
                selected: _origins.contains(unknownOrigin),
                onSelected: (v) => _toggleOrigin(unknownOrigin, v),
              ),
              for (final e in coffeeCountries.entries)
                FilterChip(
                  label: Text(e.value),
                  selected: _origins.contains(e.key),
                  onSelected: (v) => _toggleOrigin(e.key, v),
                ),
            ],
          ),
          heading('抽出方法'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in BrewMethod.values)
                ChoiceChip(
                  label: Text(m.label),
                  selected: _brewMethod == m,
                  onSelected: (v) => setState(() => _brewMethod = v ? m : null),
                ),
            ],
          ),
          heading('飲んだ場所'),
          TextField(
            controller: _place,
            decoration: const InputDecoration(
              hintText: '例：自宅、駅前のカフェ',
              border: OutlineInputBorder(),
            ),
          ),
          heading('メモ'),
          TextField(
            controller: _memo,
            minLines: 3,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: '味の感想など',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
