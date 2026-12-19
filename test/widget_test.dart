import 'package:coffee_log/main.dart';
import 'package:coffee_log/map_shading.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

  testWidgets('map prototype opens', (tester) async {
    await tester.pumpWidget(const CoffeeLogApp());
    expect(find.text('コーヒーマップ（試作）'), findsOneWidget);
  });
}
