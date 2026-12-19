import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/coffee_record.dart';

/// 記録をブラウザ（または端末）の中へ保存し、読み込む。
class RecordStorage {
  static const _storageKey = 'coffee_log_records_v1';

  /// 保存済みの記録を読み込む。保存データがない・壊れているときは空。
  Future<List<CoffeeRecord>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonText = prefs.getString(_storageKey);
    if (jsonText == null) return [];
    try {
      final list = jsonDecode(jsonText) as List;
      return [
        for (final item in list)
          CoffeeRecord.fromJson(item as Map<String, dynamic>),
      ];
    } on FormatException catch (error) {
      debugPrint('保存データを読み込めませんでした: $error');
      return [];
    } on TypeError catch (error) {
      debugPrint('保存データを読み込めませんでした: $error');
      return [];
    }
  }

  Future<void> save(List<CoffeeRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode([for (final r in records) r.toJson()]),
    );
  }
}
