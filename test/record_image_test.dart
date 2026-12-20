import 'dart:convert';
import 'dart:typed_data';

import 'package:coffee_log/data/image_storage.dart';
import 'package:coffee_log/data/record_store.dart';
import 'package:coffee_log/models/coffee_record.dart';
import 'package:coffee_log/screens/record_edit_screen.dart';
import 'package:coffee_log/widgets/record_image.dart';
import 'package:coffee_log/widgets/record_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pick_origins.dart';

/// 1×1 の PNG。
final Uint8List png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

class MemoryImages implements ImageStorage {
  final Map<String, Uint8List> saved = {};
  bool full = false;

  @override
  Future<Uint8List?> read(String id) async => saved[id];

  @override
  Future<void> write(String id, Uint8List bytes) async {
    if (full) throw StateError('full');
    saved[id] = bytes;
  }

  @override
  Future<void> delete(String id) async => saved.remove(id);
}

void main() {
  late MemoryImages images;
  late RecordStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    images = MemoryImages();
    store = RecordStore(images: images);
    await store.load();
  });

  Future<void> openEditor(WidgetTester tester, [CoffeeRecord? record]) async {
    useTallPhone(tester);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RecordEditScreen(
                  store: store,
                  record: record,
                  pickImage: () async => png,
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  CoffeeRecord withImage(String id) => CoffeeRecord(
    id: 'a',
    drankAt: DateTime(2026, 12, 20),
    origins: ['br'],
    imageId: id,
  );

  test('a record saved before images existed still loads', () {
    final json = withImage('x').toJson()..remove('imageId');
    expect(CoffeeRecord.fromJson(json).imageId, isNull);
    expect(CoffeeRecord.fromJson(withImage('x').toJson()).imageId, 'x');
  });

  testWidgets('an image can be added and then taken off', (tester) async {
    await openEditor(tester);
    await tester.ensureVisible(find.text('画像'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('画像を追加'));
    await tester.pumpAndSettle();
    expect(find.text('別の画像にする'), findsOneWidget);
    expect(images.saved, isEmpty); // 保存を押すまでは書き込まない。

    await pickOrigins(tester, ['ブラジル']);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(images.saved[store.records.single.imageId], png);

    await openEditor(tester, store.records.single);
    await tester.ensureVisible(find.text('画像'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('外す'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(store.records.single.imageId, isNull);
    expect(images.saved, isEmpty);
  });

  testWidgets('the record is kept open when the image cannot be saved', (
    tester,
  ) async {
    store.add(CoffeeRecord(id: 'a', drankAt: DateTime(2026), origins: ['br']));
    images.full = true;
    await openEditor(tester, store.records.single);
    await tester.ensureVisible(find.text('画像'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('画像を追加'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.textContaining('画像を保存できませんでした'), findsOneWidget);
    expect(store.records.single.imageId, isNull);
  });

  test('deleting a record deletes its image', () async {
    images.saved['x'] = png;
    store
      ..add(withImage('x'))
      ..delete('a');
    await Future<void>.delayed(Duration.zero);
    expect(images.saved, isEmpty);
  });

  testWidgets('only records with an image show a thumbnail', (tester) async {
    images.saved['x'] = png;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              RecordTile(record: withImage('x'), images: images, onTap: () {}),
              RecordTile(
                record: CoffeeRecord(
                  id: 'b',
                  drankAt: DateTime(2026),
                  origins: ['et'],
                ),
                images: images,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RecordThumbnail), findsOneWidget);
    expect(find.bySemanticsLabel('記録の画像'), findsOneWidget);
  });
}
