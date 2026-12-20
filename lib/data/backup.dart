import 'dart:convert';
import 'dart:typed_data';

import '../models/coffee_record.dart';
import 'image_storage.dart';
import 'record_store.dart';

const _appName = 'coffee_log';
const _version = 1;

/// 読み込んだ結果。[added] 杯を足し、[skipped] 杯はすでにあったので触らなかった。
typedef RestoreResult = ({int added, int skipped});

/// すべての記録と画像を、1つのファイルの中身にまとめる。
Future<Uint8List> createBackup(RecordStore store) async {
  final records = store.records;
  final images = <String, String>{};
  for (final r in records) {
    final id = r.imageId;
    if (id == null) continue;
    final bytes = await store.images.read(id);
    if (bytes != null) images[id] = base64Encode(bytes);
  }
  return utf8.encode(
    jsonEncode({
      'app': _appName,
      'version': _version,
      'createdAt': DateTime.now().toIso8601String(),
      'records': [for (final r in records) r.toJson()],
      'images': images,
    }),
  );
}

/// バックアップの記録を今の記録に足す。今ある記録は消さず、書き換えない。
///
/// このアプリのバックアップでないときは [FormatException] を投げ、何も変えない。
Future<RestoreResult> restoreBackup(RecordStore store, Uint8List file) async {
  final (records, images) = _parse(file);
  final existing = {for (final r in store.records) r.id};
  final added = [
    for (final r in records)
      if (existing.add(r.id)) r,
  ];
  await _writeImages(store.images, {
    for (final r in added)
      ?r.imageId: ?images[r.imageId],
  });
  store.addAll(added);
  return (added: added.length, skipped: records.length - added.length);
}

(List<CoffeeRecord>, Map<String, Uint8List>) _parse(Uint8List file) {
  try {
    final json = jsonDecode(utf8.decode(file)) as Map<String, dynamic>;
    if (json['app'] != _appName || json['version'] != _version) {
      throw const FormatException('対応していないファイル');
    }
    return (
      [
        for (final r in json['records'] as List)
          CoffeeRecord.fromJson(r as Map<String, dynamic>),
      ],
      {
        for (final e in (json['images'] as Map<String, dynamic>).entries)
          e.key: base64Decode(e.value as String),
      },
    );
  } on TypeError {
    throw const FormatException('中身の形が違う');
  }
}

/// 途中で保存できなくなったら、それまでに書いた画像を消して元に戻す。
Future<void> _writeImages(
  ImageStorage storage,
  Map<String, Uint8List> images,
) async {
  final written = <String>[];
  try {
    for (final e in images.entries) {
      await storage.write(e.key, e.value);
      written.add(e.key);
    }
  } catch (_) {
    for (final id in written) {
      await storage.delete(id);
    }
    rethrow;
  }
}
