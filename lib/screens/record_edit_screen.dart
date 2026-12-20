import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../coffee_countries.dart';
import '../data/image_picking.dart';
import '../data/record_store.dart';
import '../format.dart';
import '../models/coffee_record.dart';
import '../summary.dart';
import '../widgets/panel.dart';
import '../widgets/rating_stars.dart';
import '../widgets/record_image.dart';
import 'origin_picker_screen.dart';

/// 1杯の記録を新しく作る、または直す画面。
class RecordEditScreen extends StatefulWidget {
  const RecordEditScreen({
    super.key,
    required this.store,
    this.record,
    this.pickImage = pickImageFromDevice,
  });

  final RecordStore store;

  /// 直す記録。null なら新しい記録。
  final CoffeeRecord? record;

  /// 画像を1枚選ぶ処理。テストで差し替える。
  final Future<Uint8List?> Function() pickImage;

  @override
  State<RecordEditScreen> createState() => _RecordEditScreenState();
}

class _RecordEditScreenState extends State<RecordEditScreen> {
  late DateTime _drankAt;
  late Set<String> _origins;
  late int _rating;
  RoastLevel? _roast;
  BrewMethod? _brewMethod;
  late final TextEditingController _place;
  late final TextEditingController _memo;

  /// 今見せている画像。
  Uint8List? _image;

  /// 画像を選び直した、または外したか。
  bool _imageChanged = false;
  bool _saving = false;

  /// すぐ選べるように出しておく、よく飲む国。
  late final List<String> _usualOrigins;

  bool get _isNew => widget.record == null;

  @override
  void initState() {
    super.initState();
    final r = widget.record;
    _drankAt = r?.drankAt ?? DateTime.now();
    _origins = {...?r?.origins};
    _rating = r?.rating ?? 0;
    _roast = r?.roast;
    _brewMethod = r?.brewMethod;
    _place = TextEditingController(text: r?.place ?? '');
    _memo = TextEditingController(text: r?.memo ?? '');
    final usual = cupsByCountry(widget.store.records).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    _usualOrigins = [for (final e in usual.take(5)) e.key];
    _loadImage();
  }

  @override
  void dispose() {
    _place.dispose();
    _memo.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _loadImage() async {
    final id = widget.record?.imageId;
    if (id == null) return;
    try {
      final bytes = await widget.store.images.read(id);
      if (mounted && !_imageChanged) setState(() => _image = bytes);
    } catch (error) {
      if (mounted) _showMessage('画像を読み込めませんでした');
    }
  }

  Future<void> _pickImage() async {
    try {
      final bytes = await widget.pickImage();
      if (bytes == null || !mounted) return;
      setState(() {
        _image = bytes;
        _imageChanged = true;
      });
    } catch (error) {
      if (mounted) _showMessage('この画像は使えませんでした');
    }
  }

  void _removeImage() {
    setState(() {
      _image = null;
      _imageChanged = true;
    });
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
    setState(() => _origins = toggleOrigin(_origins, code, selected));
  }

  Future<void> _openOriginPicker() async {
    final picked = await Navigator.of(context).push(
      MaterialPageRoute<Set<String>>(
        builder: (_) => OriginPickerScreen(selected: _origins),
      ),
    );
    // 何も選ばずに決定したときは、「不明」の選択を残す。
    if (picked == null || !mounted) return;
    if (picked.isEmpty && _origins.contains(unknownOrigin)) return;
    setState(() => _origins = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_origins.isEmpty) {
      _showMessage('原産国を選んでください（わからなければ「不明」）');
      return;
    }
    var imageId = widget.record?.imageId;
    if (_imageChanged) {
      final image = _image;
      imageId = image == null ? null : widget.store.newId();
      if (image != null) {
        _saving = true;
        try {
          await widget.store.images.write(imageId!, image);
        } catch (error) {
          if (mounted) _showMessage('画像を保存できませんでした。画像を外すと記録だけ保存できます');
          return;
        } finally {
          _saving = false;
        }
        if (!mounted) return;
      }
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
      roast: _roast,
      brewMethod: _brewMethod,
      place: _place.text.trim(),
      memo: _memo.text.trim(),
      imageId: imageId,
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
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
    const gap = SizedBox(height: 18);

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
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading('日時'),
                Wrap(
                  spacing: 8,
                  runSpacing: 0,
                  children: [
                    OutlinedButton(
                      onPressed: _pickDate,
                      child: Text(formatDay(_drankAt)),
                    ),
                    OutlinedButton(
                      onPressed: _pickTime,
                      child: Text(formatTime(_drankAt)),
                    ),
                  ],
                ),
                gap,
                heading('評価'),
                RatingStars(
                  rating: _rating,
                  size: 32,
                  onChanged: (v) => setState(() => _rating = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading('原産国（必須）'),
                Wrap(
                  spacing: 8,
                  runSpacing: 0,
                  children: [
                    for (final code in {
                      ..._usualOrigins,
                      ..._origins,
                    }.where((c) => c != unknownOrigin))
                      FilterChip(
                        label: Text(countryName(code)),
                        selected: _origins.contains(code),
                        onSelected: (v) => _toggleOrigin(code, v),
                      ),
                    FilterChip(
                      label: const Text('不明'),
                      selected: _origins.contains(unknownOrigin),
                      onSelected: (v) => _toggleOrigin(unknownOrigin, v),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: _openOriginPicker,
                  icon: const Icon(Icons.public, size: 18),
                  label: const Text('一覧から国を選ぶ'),
                ),
                gap,
                heading('焙煎度'),
                Wrap(
                  spacing: 8,
                  runSpacing: 0,
                  children: [
                    for (final r in RoastLevel.values)
                      ChoiceChip(
                        label: Text(r.label),
                        showCheckmark: false,
                        selected: _roast == r,
                        onSelected: (v) =>
                            setState(() => _roast = v ? r : null),
                      ),
                  ],
                ),
                gap,
                heading('淹れ方'),
                Wrap(
                  spacing: 8,
                  runSpacing: 0,
                  children: [
                    for (final m in BrewMethod.values)
                      ChoiceChip(
                        label: Text(m.label),
                        showCheckmark: false,
                        selected: _brewMethod == m,
                        onSelected: (v) =>
                            setState(() => _brewMethod = v ? m : null),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading('画像'),
                ImageField(
                  bytes: _image,
                  onPick: _pickImage,
                  onRemove: _removeImage,
                ),
                gap,
                heading('飲んだ場所'),
                TextField(
                  controller: _place,
                  decoration: const InputDecoration(
                    hintText: '例：自宅、駅前のカフェ',
                    border: OutlineInputBorder(),
                  ),
                ),
                gap,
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
          ),
        ],
      ),
    );
  }
}
