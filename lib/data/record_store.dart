import 'package:flutter/foundation.dart';

import '../models/coffee_record.dart';
import 'record_storage.dart';

/// 記録を持ち、変更があれば画面に知らせて保存する。
class RecordStore extends ChangeNotifier {
  RecordStore({RecordStorage? storage}) : _storage = storage ?? RecordStorage();

  final RecordStorage _storage;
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

  /// [record] と同じ ID の記録を置き換える。
  void update(CoffeeRecord record) {
    final index = _records.indexWhere((r) => r.id == record.id);
    if (index < 0) return;
    _records[index] = record;
    _changed();
  }

  void delete(String id) {
    _records.removeWhere((r) => r.id == id);
    _changed();
  }

  void _changed() {
    notifyListeners();
    _storage.save(_records);
  }
}
