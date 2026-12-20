import 'package:coffee_log/models/coffee_record.dart';
import 'package:coffee_log/summary.dart';
import 'package:flutter_test/flutter_test.dart';

CoffeeRecord cup(List<String> origins, [int day = 1]) => CoffeeRecord(
  id: '$day-$origins',
  drankAt: DateTime(2026, 12, day, 9, 30),
  origins: origins,
);

void main() {
  test('a blend is one cup for the day', () {
    final days = cupsByDay([
      cup(['br', 'et']),
      cup(['co']),
      cup(['br'], 2),
    ]);
    expect(days[DateTime(2026, 12, 1)], 2);
    expect(days[DateTime(2026, 12, 2)], 1);
  });

  test('a blend is split between its countries and unknown is left out', () {
    final cups = cupsByCountry([
      cup(['br', 'et', 'co']),
      cup(['br']),
      cup([unknownOrigin]),
    ]);
    expect(cups['br'], closeTo(4 / 3, 1e-9));
    expect(cups.containsKey(unknownOrigin), isFalse);
    expect(cups.values.reduce((a, b) => a + b), closeTo(2, 1e-9));
  });

  test('there is no top country on a tie', () {
    expect(topCountry({}), isNull);
    expect(topCountry({'br': 1, 'et': 1}), isNull);
    expect(topCountry({'br': 1, 'et': 2}), 'et');
  });
}
