import 'package:coffee_log/data/record_store.dart';
import 'package:coffee_log/main.dart';
import 'package:coffee_log/models/coffee_record.dart';
import 'package:coffee_log/summary.dart';
import 'package:coffee_log/widgets/country_flag.dart';
import 'package:coffee_log/widgets/rating_stars.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

var _id = 0;
CoffeeRecord cup(
  List<String> origins, {
  int rating = 0,
  BrewMethod? method,
  DateTime? at,
}) => CoffeeRecord(
  id: '${_id++}',
  drankAt: at ?? DateTime.now(),
  origins: origins,
  rating: rating,
  brewMethod: method,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('one great cup is not enough to rank, and unrated cups are ignored', () {
    final rated = ratedCountries([
      cup(['ke'], rating: 5),
      cup(['ke']),
      cup(['br'], rating: 3),
      cup(['br', 'et'], rating: 4),
      cup(['et'], rating: 5),
      cup([unknownOrigin], rating: 5),
      cup([unknownOrigin], rating: 5),
    ]);
    expect(rated.map((r) => r.code), ['et', 'br']);
    expect(rated.first.average, 4.5);
  });

  test('months run up to now and cross the year', () {
    final months = cupsByMonth([
      cup(['br'], at: DateTime(2026, 12, 31, 23)),
      cup(['br'], at: DateTime(2027, 2, 1)),
      cup(['br'], at: DateTime(2026, 8, 31)),
    ], DateTime(2027, 2, 10));
    expect(months.map((m) => m.key.month), [9, 10, 11, 12, 1, 2]);
    expect(months.map((m) => m.value), [0, 0, 0, 1, 0, 1]);
  });

  test('origins beyond the top five are put together', () {
    const five = {'br': 6.0, 'et': 5.0, 'co': 4.0, 'ke': 3.0, 'id': 2.0};
    final seven = originShares({...five, 'pe': 1, 'vn': 0.5});
    expect(seven.map((s) => s.code), ['br', 'et', 'co', 'ke', 'id', null]);
    expect(seven.last.countries, 2);
    expect(seven.last.cups, 1.5);
    // 残りが1か国だけなら、まとめずに国の名前を出す。
    expect(originShares({...five, 'pe': 1}).last.code, 'pe');
    expect(originShares({}), isEmpty);
  });

  testWidgets('the stats show favourites on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = RecordStore();
    await store.load();
    await tester.pumpWidget(CoffeeLogApp(store: store));
    await tester.tap(find.text('統計'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ここに好みが出てきます'), findsOneWidget);

    // いちばん長い国名でも、はみ出さない。
    store
      ..add(cup(['pg'], rating: 5, method: BrewMethod.siphon))
      ..add(cup(['pg'], rating: 4, method: BrewMethod.siphon))
      ..add(cup(['us'], method: BrewMethod.handDrip))
      ..add(cup([unknownOrigin]));
    await tester.pumpAndSettle();
    expect(find.text('パプアニューギニア'), findsNWidgets(2));
    expect(tester.widget<AverageStars>(find.byType(AverageStars)).average, 4.5);
    expect(find.byType(CountryFlag), findsNWidgets(3));
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('25%'), findsNWidgets(2));
    expect(find.text('産地不明'), findsOneWidget);
    expect(find.text('アメリカ（ハワイなど）'), findsOneWidget);

    // 上位だけにすると産地不明が消え、残りの合計が100%になる。
    await tester.tap(find.text('上位5位だけ'));
    await tester.pumpAndSettle();
    expect(find.text('産地不明'), findsNothing);
    expect(find.text('67%'), findsOneWidget);
    expect(find.text('33%'), findsOneWidget);
    await tester.tap(find.text('すべて表示'));
    await tester.pumpAndSettle();
    expect(find.text('産地不明'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('月ごとの杯数'),
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    expect(find.text('サイフォン'), findsOneWidget);
  });
}
