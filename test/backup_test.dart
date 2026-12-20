import 'dart:convert';
import 'dart:typed_data';

import 'package:coffee_log/data/backup.dart';
import 'package:coffee_log/data/image_storage.dart';
import 'package:coffee_log/data/record_store.dart';
import 'package:coffee_log/models/coffee_record.dart';
import 'package:coffee_log/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryImages implements ImageStorage {
  final Map<String, Uint8List> saved = {};

  /// この枚数まで書き込める。
  int room = 100;

  @override
  Future<Uint8List?> read(String id) async => saved[id];

  @override
  Future<void> write(String id, Uint8List bytes) async {
    if (saved.length >= room) throw StateError('full');
    saved[id] = bytes;
  }

  @override
  Future<void> delete(String id) async => saved.remove(id);
}

CoffeeRecord cup(String id, {String? imageId, String memo = ''}) =>
    CoffeeRecord(
      id: id,
      drankAt: DateTime(2026, 12, 20, 8, 30),
      origins: ['br', 'et'],
      rating: 4,
      brewMethod: BrewMethod.siphon,
      place: '自宅',
      memo: memo,
      imageId: imageId,
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  (RecordStore, MemoryImages) newStore() {
    final images = MemoryImages();
    return (RecordStore(images: images), images);
  }

  Future<Uint8List> backupOfTwo() async {
    final (store, images) = newStore();
    images.saved['p1'] = Uint8List.fromList([1, 2, 3]);
    images.saved['p2'] = Uint8List.fromList([4, 5]);
    store.addAll([
      cup('a', imageId: 'p1', memo: 'すっきり☕'),
      cup('b', imageId: 'p2'),
    ]);
    return createBackup(store);
  }

  test('records and images come back on an empty device', () async {
    final (store, images) = newStore();
    final result = await restoreBackup(store, await backupOfTwo());
    expect(result, (added: 2, skipped: 0));
    final a = store.records.firstWhere((r) => r.id == 'a');
    expect(a.toJson(), cup('a', imageId: 'p1', memo: 'すっきり☕').toJson());
    expect(images.saved['p1'], [1, 2, 3]);
  });

  test('records already there are left as they are', () async {
    final (store, images) = newStore();
    store.add(cup('a', memo: '書き直した'));
    final result = await restoreBackup(store, await backupOfTwo());
    expect(result, (added: 1, skipped: 1));
    expect(store.records.firstWhere((r) => r.id == 'a').memo, '書き直した');
    expect(images.saved.keys, ['p2']);
  });

  test('a file from elsewhere changes nothing', () async {
    final (store, _) = newStore();
    store.add(cup('a'));
    final good =
        jsonDecode(utf8.decode(await backupOfTwo())) as Map<String, dynamic>;
    for (final text in [
      'hello',
      '[]',
      '{}',
      jsonEncode({...good, 'app': 'other'}),
      jsonEncode({...good, 'version': 2}),
      jsonEncode({
        ...good,
        'records': [
          {'id': 1},
        ],
      }),
    ]) {
      await expectLater(
        restoreBackup(store, utf8.encode(text)),
        throwsFormatException,
        reason: text,
      );
    }
    await expectLater(
      restoreBackup(store, Uint8List.fromList([0xff, 0xd8, 0xff])),
      throwsFormatException,
    );
    expect(store.records.length, 1);
  });

  test('running out of room leaves nothing half restored', () async {
    final (store, images) = newStore();
    images.room = 1;
    await expectLater(
      restoreBackup(store, await backupOfTwo()),
      throwsStateError,
    );
    expect(store.records, isEmpty);
    expect(images.saved, isEmpty);
  });

  testWidgets('a backup can be saved and read back from the settings', (
    tester,
  ) async {
    final (store, _) = newStore();
    store.add(cup('a'));
    Uint8List? file;
    String? fileName;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          store: store,
          saveFile: (bytes, name) async {
            file = bytes;
            fileName = name;
          },
          openFile: () async => file,
        ),
      ),
    );
    await tester.tap(find.text('1杯の記録を書き出す'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存先を選ぶ'));
    await tester.pumpAndSettle();
    expect(fileName, matches(r'^coffee-backup-\d{8}-\d{4}\.json$'));

    store.delete('a');
    await tester.pumpAndSettle();
    expect(find.text('書き出す記録がまだありません'), findsOneWidget);

    await tester.tap(find.text('ファイルを選ぶ'));
    await tester.pumpAndSettle();
    expect(find.text('1杯の記録を戻しました'), findsOneWidget);
    expect(store.records.single.id, 'a');
  });

  testWidgets('all records go only after confirming', (tester) async {
    final (store, images) = newStore();
    images.saved['p1'] = Uint8List.fromList([1]);
    store.addAll([cup('a', imageId: 'p1'), cup('b')]);
    await tester.pumpWidget(MaterialApp(home: SettingsScreen(store: store)));

    await tester.tap(find.text('すべての記録を消す'));
    await tester.pumpAndSettle();
    expect(find.text('2杯の記録をすべて消しますか？'), findsOneWidget);
    await tester.tap(find.text('やめる'));
    await tester.pumpAndSettle();
    expect(store.records.length, 2);

    await tester.tap(find.text('すべての記録を消す'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('すべて消す'));
    await tester.pumpAndSettle();
    expect(store.records, isEmpty);
    expect(images.saved, isEmpty);

    // 開き直しても消えたまま。
    final reloaded = RecordStore(images: images);
    await reloaded.load();
    expect(reloaded.records, isEmpty);
  });
}
