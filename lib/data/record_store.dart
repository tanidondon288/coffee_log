import 'package:flutter/foundation.dart';

import '../models/coffee_record.dart';
import 'image_storage.dart';
import 'record_storage.dart';

/// 記録を持ち、変更があれば画面に知らせて保存する。
class RecordStore extends ChangeNotifier {
  RecordStore({RecordStorage? storage, ImageStorage? images})
    : _storage = storage ?? RecordStorage(),
      images = images ?? HiveImageStorage();

  final RecordStorage _storage;

  /// 記録に付けた画像。
  final ImageStorage images;
  List<CoffeeRecord> _records = [];
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;

  /// 新しい順に並べた記録。
  List<CoffeeRecord> get records => List.unmodifiable(
    [..._records]..sort((a, b) => b.drankAt.compareTo(a.drankAt)),
  );

  Future<void> load() async {
    _records = await _storage.load();
    _isLoaded = true;
    notifyListeners();
  }

  /// 新しい記録用の ID を作る。
  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  void add(CoffeeRecord record) {
    _records.add(record);
    _changed();
  }

  /// まとめて足す。
  void addAll(Iterable<CoffeeRecord> records) {
    _records.addAll(records);
    _changed();
  }

  /// [record] と同じ ID の記録を置き換える。
  void update(CoffeeRecord record) {
    final index = _records.indexWhere((r) => r.id == record.id);
    if (index < 0) return;
    final oldImageId = _records[index].imageId;
    _records[index] = record;
    _changed();
    if (oldImageId != record.imageId) _deleteImage(oldImageId);
  }

  void delete(String id) {
    final index = _records.indexWhere((r) => r.id == id);
    if (index < 0) return;
    final removed = _records.removeAt(index);
    _changed();
    _deleteImage(removed.imageId);
  }

  /// すべての記録と、付けた画像を消す。
  Future<void> deleteAll() async {
    final removed = _records;
    _records = [];
    _changed();
    for (final r in removed) {
      await _deleteImage(r.imageId);
    }
  }

  /// 使わなくなった画像を消す。消せなくても記録には影響しない。
  Future<void> _deleteImage(String? id) async {
    if (id == null) return;
    try {
      await images.delete(id);
    } catch (error) {
      debugPrint('画像を消せませんでした: $error');
    }
  }

  void _changed() {
    notifyListeners();
    _storage.save(_records);
  }
}
