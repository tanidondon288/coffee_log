import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 入力画面から国の一覧を開き、[names] の国を選んで決定する。
Future<void> pickOrigins(WidgetTester tester, List<String> names) async {
  final open = find.text('一覧から国を選ぶ');
  await tester.ensureVisible(open);
  await tester.pumpAndSettle();
  await tester.tap(open);
  await tester.pumpAndSettle();
  for (final name in names) {
    await tester.tap(find.widgetWithText(FilterChip, name));
    await tester.pump();
  }
  await tester.tap(find.text('決定'));
  await tester.pumpAndSettle();
}

/// 入力画面が全部入る、縦長のスマホの画面にする。
void useTallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(375, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
