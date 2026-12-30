import 'package:digital_khata/features/sales/performance.dart';
import 'package:digital_khata/features/sales/performance_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

PerformanceLine line(
  String product,
  String? category,
  String? brand,
  String unit,
  int quantity, {
  int? revenue,
}) {
  final sale = revenue != null;
  return PerformanceLine.fromJson({
    'productId': product,
    (sale ? 'productSnapshot' : 'product'): <String, dynamic>{
      'name': product,
      'unit': unit,
      if (category != null) ...{
        'categoryId': category,
        'category': {'name': category},
      },
      'brandId': brand,
      if (brand != null) 'brand': {'name': brand},
    },
    if (sale) ...{
      'revenuePaisa': '$revenue',
      'soldMilli': '$quantity',
    } else
      'availableMilli': '$quantity',
  }, sale: sale);
}

void main() {
  final data = [
    line('Chicken', 'Noodles', 'Wai Wai', 'PACKET', 2000, revenue: 5000),
    line('Hot', 'Noodles', 'Current', 'PACKET', 3000, revenue: 4500),
    line('Salty', 'Biscuits', 'Current', 'PACKET', 1000, revenue: 1000),
    line('Loose', 'Grains', null, 'KG', 1250, revenue: 2000),
    line('Chicken', 'Noodles', 'Wai Wai', 'PACKET', 7000),
    line('Hot', 'Noodles', 'Current', 'PACKET', 1000),
  ];
  test(
    'Compare quantities only in the selected unit and include stock once',
    () {
      final categories = PerformanceGroup.rank(data, Breakdown.category, null);
      final noodles = categories.first;
      expect(noodles.revenue, 9500);
      expect(noodles.sold, {'PACKET': 5000});
      expect(noodles.available, {'PACKET': 8000});
      expect(
        PerformanceGroup.rank(
          noodles.lines,
          Breakdown.brand,
          null,
        ).first.dimension.name,
        'Wai Wai',
      );
      expect(
        PerformanceGroup.rank(
          noodles.lines,
          Breakdown.brand,
          'PACKET',
        ).first.dimension.name,
        'Current',
      );
      final brands = PerformanceGroup.rank(data, Breakdown.brand, null);
      expect(brands.first.revenue, 5500);
      expect(brands.first.sold['PACKET'], 4000);
      expect(PerformanceGroup.rank(data, Breakdown.product, 'KG').single.sold, {
        'KG': 1250,
      });
      expect(
        line('Earlier', null, null, 'KG', 2000, revenue: 100).category.name,
        'Category not recorded',
      );
    },
  );
  testWidgets('Category and brand drilldown, product stock and unit ranking', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          performanceProvider.overrideWith((ref, period) async => data),
        ],
        child: const MaterialApp(home: PerformanceScreen()),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tap(String label) async {
      await t.tap(find.text(label).last);
      await t.pumpAndSettle();
    }

    await tap('Noodles');
    expect(find.text('Wai Wai'), findsOneWidget);
    await tap('Wai Wai');
    expect(find.text('Wai Wai Chicken'), findsOneWidget);
    expect(find.text('In stock now  7 packets'), findsNWidgets(2));
    await tap('Brands');
    expect(find.text('Unbranded'), findsOneWidget);
    await tap('Revenue · all units');
    await tap('Quantity sold · kg');
    expect(find.text('Sold  1.25 kg'), findsOneWidget);
    expect(find.text('Current'), findsNothing);
  });
}
