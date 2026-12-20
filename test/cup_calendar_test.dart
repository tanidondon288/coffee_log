import 'package:coffee_log/widgets/cup_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the numbers switch between dates and cups', (tester) async {
    DateTime? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CupCalendar(
            month: DateTime(2026, 12),
            today: DateTime(2026, 12, 20),
            cups: {DateTime(2026, 12, 3): 2, DateTime(2026, 12, 9): 12},
            onDayTap: (d) => tapped = d,
            onMonthChanged: (_) {},
          ),
        ),
      ),
    );
    Finder inDay(int day, String text) => find.descendant(
      of: find.byKey(ValueKey('day-$day')),
      matching: find.text(text),
    );
    expect(inDay(3, '3'), findsOneWidget);
    expect(inDay(20, '20'), findsOneWidget);

    await tester.tap(find.text('杯数を表示'));
    await tester.pump();
    expect(inDay(3, '2'), findsOneWidget);
    expect(inDay(9, '12'), findsOneWidget);
    expect(inDay(20, ''), findsOneWidget); // 0杯の日は空白。
    await tester.tap(find.byKey(const ValueKey('day-3')));
    expect(tapped, DateTime(2026, 12, 3));

    await tester.tap(find.text('日付を表示'));
    await tester.pump();
    expect(inDay(20, '20'), findsOneWidget);
  });
}
