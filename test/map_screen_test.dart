import 'package:coffee_log/data/record_store.dart';
import 'package:coffee_log/main.dart';
import 'package:coffee_log/models/coffee_record.dart';
import 'package:coffee_log/summary.dart';
import 'package:coffee_log/widgets/country_flag.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

CoffeeRecord cup(DateTime at, List<String> origins) =>
    CoffeeRecord(id: '$at$origins', drankAt: at, origins: origins);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('both ends of a period are included', () {
    final records = [
      cup(DateTime(2026, 11, 30, 23, 59), ['br']),
      cup(DateTime(2026, 12, 1), ['et']),
      cup(DateTime(2026, 12, 31, 23, 59), ['co']),
      cup(DateTime(2027), ['ke']),
    ];
    final inDecember = recordsBetween(
      records,
      DateTime(2026, 12, 1),
      DateTime(2026, 12, 31),
    );
    expect(inDecember.map((r) => r.origins.single), ['et', 'co']);
  });

  testWidgets('the map follows the records and the chosen period', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = RecordStore();
    await store.load();
    final now = DateTime.now();
    await tester.pumpWidget(CoffeeLogApp(store: store));
    await tester.tap(find.text('マップ'));
    await tester.pumpAndSettle();
    expect(find.text('この期間の記録はありません'), findsOneWidget);

    store
      ..add(cup(now, ['br', 'et']))
      ..add(cup(now, [unknownOrigin]))
      ..add(cup(DateTime(now.year - 1, 6), ['br']));
    await tester.pumpAndSettle();
    expect(find.text('3杯・2か国'), findsOneWidget);
    expect(find.text('1.5杯'), findsOneWidget);
    expect(find.text('0.5杯'), findsOneWidget);
    expect(find.textContaining('産地不明が1杯'), findsOneWidget);

    await tester.tap(find.text('今月'));
    await tester.pumpAndSettle();
    expect(find.text('2杯・2か国'), findsOneWidget);
    expect(find.text('0.5杯'), findsNWidgets(2));

    // 茶色の地図でも、一覧の国旗は残る。
    expect(find.byType(CountryFlag), findsNWidgets(2));
    await tester.tap(find.text('茶色で表示'));
    await tester.pumpAndSettle();
    expect(find.byType(CountryFlag), findsNWidgets(2));

    await tester.tap(find.text('ブラジル'));
    await tester.pumpAndSettle();
    expect(find.text('ブラジル　0.5杯'), findsOneWidget);
  });
}
