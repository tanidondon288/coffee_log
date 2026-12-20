import 'package:coffee_log/coffee_countries.dart';
import 'package:coffee_log/map_shading.dart';
import 'package:coffee_log/widgets/coffee_map.dart';
import 'package:coffee_log/widgets/country_flag.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('every origin has a shape on the map and a flag', (tester) async {
    final onMap = {for (final c in worldCountries) c.code};
    expect(coffeeCountries.keys.where((c) => !onMap.contains(c)), isEmpty);
    await tester.runAsync(() async {
      for (final code in coffeeCountries.keys) {
        final data = await rootBundle.load(flagAsset(code));
        final image = await decodeImageFromList(data.buffer.asUint8List());
        expect(image.width, greaterThan(0), reason: code);
      }
    });
  });

  test('flags get stronger with more cups and never vanish', () {
    expect(flagOpacity(0.01), greaterThan(0.25));
    expect(flagOpacity(0.5), greaterThan(flagOpacity(0.1)));
    expect(flagOpacity(1), closeTo(1, 1e-9));
  });

  testWidgets('tapping finds the country, and null for the sea', (
    tester,
  ) async {
    final taps = <String?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: CoffeeMap(
            shares: const {'br': 1, 'et': 0.2},
            useFlags: true,
            selected: 'br',
            onTap: taps.add,
          ),
        ),
      ),
    );
    final rect = tester.getRect(find.byType(CoffeeMap));
    final brazil = worldCountries
        .firstWhere((c) => c.code == 'br')
        .outline
        .getBounds()
        .center;
    await tester.tapAt(rect.topLeft + brazil * (rect.width / mapSize.width));
    await tester.tapAt(rect.topLeft + const Offset(2, 200));
    expect(taps, ['br', null]);
  });
}
