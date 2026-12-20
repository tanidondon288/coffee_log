import 'package:coffee_log/coffee_countries.dart';
import 'package:coffee_log/data/record_store.dart';
import 'package:coffee_log/main.dart';
import 'package:coffee_log/models/coffee_record.dart';
import 'package:coffee_log/screens/origin_picker_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pick_origins.dart';

void main() {
  test('every country is in exactly one region', () {
    final codes = [for (final r in coffeeRegions.values) ...r];
    expect(codes.length, coffeeCountries.length);
    expect(codes.toSet(), coffeeCountries.keys.toSet());
  });

  test('unknown and countries exclude each other', () {
    expect(toggleOrigin({'br', 'et'}, unknownOrigin, true), {unknownOrigin});
    expect(toggleOrigin({unknownOrigin}, 'br', true), {'br'});
    expect(toggleOrigin({'br', 'et'}, 'br', false), {'et'});
  });

  testWidgets('a usual country takes one tap and others join from the list', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = RecordStore();
    await store.load();
    store.add(
      CoffeeRecord(id: 'old', drankAt: DateTime(2026), origins: ['ke']),
    );
    await tester.pumpWidget(CoffeeLogApp(store: store));
    await tester.tap(find.text('1杯を記録'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilterChip, 'ケニア'));
    await tester.pump();
    await pickOrigins(tester, ['ペルー']);
    expect(find.widgetWithText(FilterChip, 'ペルー'), findsOneWidget);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(store.records.first.origins, unorderedEquals(['ke', 'pe']));
  });
}
