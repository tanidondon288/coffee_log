import 'package:coffee_log/data/record_store.dart';
import 'package:coffee_log/main.dart';
import 'package:coffee_log/map_shading.dart';
import 'package:coffee_log/models/coffee_record.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pick_origins.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('countries with more cups are darker', () {
    final light = shadeFor(1, 10);
    final dark = shadeFor(10, 10);
    expect(dark.computeLuminance(), lessThan(light.computeLuminance()));
    expect(shadeFor(0, 10), noCupsColor);
  });

  test('cups are shown to one decimal place', () {
    expect(formatCups(1 / 3), '0.3');
    expect(formatCups(0.5), '0.5');
    expect(formatCups(12), '12');
  });

  test('a record survives a JSON round trip', () {
    final record = CoffeeRecord(
      id: '1',
      drankAt: DateTime(2026, 12, 19, 9, 5),
      origins: ['br', 'et'],
      rating: 4,
      roast: RoastLevel.mediumDark,
      brewMethod: BrewMethod.frenchPress,
      place: '自宅',
      memo: 'すっきり',
    );
    final copy = CoffeeRecord.fromJson(record.toJson());
    expect(copy.drankAt, record.drankAt);
    expect(copy.origins, ['br', 'et']);
    expect(copy.rating, 4);
    expect(copy.roast, RoastLevel.mediumDark);
    expect(copy.brewMethod, BrewMethod.frenchPress);
    // 焙煎度がなかったころの記録も読める。
    final old = record.toJson()..remove('roast');
    expect(CoffeeRecord.fromJson(old).roast, isNull);
    expect(copy.place, '自宅');
    expect(copy.memo, 'すっきり');
  });

  test('records are saved, sorted newest first, updated and deleted', () async {
    final store = RecordStore()..load();
    await Future<void>.delayed(Duration.zero);
    store.add(
      CoffeeRecord(id: 'old', drankAt: DateTime(2026, 12, 1), origins: ['br']),
    );
    store.add(
      CoffeeRecord(
        id: 'new',
        drankAt: DateTime(2026, 12, 2),
        origins: [unknownOrigin],
      ),
    );
    expect(store.records.map((r) => r.id), ['new', 'old']);

    // 読み込み直しても残っている。
    final reloaded = RecordStore();
    await reloaded.load();
    expect(reloaded.records.map((r) => r.id), ['new', 'old']);

    reloaded.update(
      CoffeeRecord(id: 'old', drankAt: DateTime(2026, 12, 3), origins: ['co']),
    );
    expect(reloaded.records.first.origins, ['co']);
    reloaded.delete('new');
    expect(reloaded.records.map((r) => r.id), ['old']);
  });

  testWidgets('a cup can be recorded and shows in the list', (tester) async {
    useTallPhone(tester);
    final store = RecordStore();
    await store.load();
    await tester.pumpWidget(CoffeeLogApp(store: store));
    expect(find.text('今日はまだ飲んでいません'), findsOneWidget);

    await tester.tap(find.text('1杯を記録'));
    await tester.pumpAndSettle();

    // 原産国なしでは保存できない。
    await tester.tap(find.text('保存'));
    await tester.pump();
    expect(find.textContaining('原産国を選んでください'), findsOneWidget);

    await pickOrigins(tester, ['ブラジル', 'エチオピア']);
    await tester.tap(find.byTooltip('星4'));
    await tester.tap(find.text('中深煎り'));
    await tester.pump();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.text('今日は1杯'), findsOneWidget);

    // 今日の日付をタップすると、その日の記録が出る。
    final today = find.byKey(ValueKey('day-${DateTime.now().day}'));
    await tester.ensureVisible(today);
    await tester.pumpAndSettle();
    await tester.tap(today);
    await tester.pumpAndSettle();
    expect(find.text('ブラジル・エチオピア'), findsOneWidget);
    expect(find.textContaining('中深煎り'), findsOneWidget);
    expect(store.records.single.rating, 4);
  });

  testWidgets('choosing 不明 clears the countries', (tester) async {
    useTallPhone(tester);
    final store = RecordStore();
    await store.load();
    await tester.pumpWidget(CoffeeLogApp(store: store));
    await tester.tap(find.text('1杯を記録'));
    await tester.pumpAndSettle();

    await pickOrigins(tester, ['ブラジル']);
    await tester.tap(find.widgetWithText(FilterChip, '不明'));
    await tester.pump();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(store.records.single.origins, [unknownOrigin]);
    await tester.scrollUntilVisible(
      find.text('すべての記録'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('すべての記録'));
    await tester.pumpAndSettle();
    expect(find.text('原産国不明'), findsOneWidget);
  });
}
