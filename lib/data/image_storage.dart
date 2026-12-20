import 'dart:typed_data';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// 記録に付けた画像の保存場所。記録とは別に、画像の ID ごとに持つ。
abstract class ImageStorage {
  Future<Uint8List?> read(String id);
  Future<void> write(String id, Uint8List bytes);
  Future<void> delete(String id);
}

/// 端末の中に保存する。ブラウザでは、容量の大きい IndexedDB が使われる。
class HiveImageStorage implements ImageStorage {
  Future<LazyBox<Uint8List>>? _opening;

  Future<LazyBox<Uint8List>> _box() async {
    final opening = _opening ??= _open();
    try {
      return await opening;
    } catch (_) {
      // 開けなかったときは、次に使うときにもう一度試す。
      _opening = null;
      rethrow;
    }
  }

  Future<LazyBox<Uint8List>> _open() async {
    await Hive.initFlutter('coffee_log');
    return Hive.openLazyBox<Uint8List>('record_images_v1');
  }

  @override
  Future<Uint8List?> read(String id) async => (await _box()).get(id);

  @override
  Future<void> write(String id, Uint8List bytes) async =>
      (await _box()).put(id, bytes);

  @override
  Future<void> delete(String id) async => (await _box()).delete(id);
}
