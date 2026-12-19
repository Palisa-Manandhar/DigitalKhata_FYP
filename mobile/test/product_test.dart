import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:digital_khata/core/utils/money_format.dart';
import 'package:digital_khata/features/products/widgets/product_row.dart';
import 'package:digital_khata/features/products/widgets/adjust_stock_sheet.dart';
import 'package:digital_khata/features/products/screens/stock_screen.dart';
import 'package:digital_khata/features/products/screens/product_form_screen.dart';
import 'package:digital_khata/features/products/providers/product_list_provider.dart';

import 'fake_products.dart';

Widget app(Widget child, {FakeProducts? repo}) => ProviderScope(
  overrides: [
    emptyCategories,
    fakeInventory,
    productsProvider.overrideWithValue(repo ?? FakeProducts()),
  ],
  child: MaterialApp(home: Scaffold(body: child)),
);
void main() {
  test('exact paisa round trip and invalid decimals', () {
    expect(rupeesToPaisa('12.50'), 1250);
    expect(rupeesToPaisa('0.29'), 29);
    expect(rupeesToPaisa('1.009'), isNull);
    expect(paisaToRupees(105), '1.05');
  });
  for (final (n, label) in [
    (14, '14 bottles'),
    (2, '2 bottles'),
    (0, 'None left'),
  ]) {
    testWidgets('product row $label', (t) async {
      await t.pumpWidget(app(ProductRow(bottle(n))));
      expect(find.text(label), findsOneWidget);
    });
  }
  testWidgets('form rejects zero price and decimal PIECE stock', (t) async {
    t.view.physicalSize = const Size(800, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(app(const ProductFormScreen()));
    await t.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await t.enterText(fields.first, 'Soap');
    await t.enterText(fields.at(1), '0');
    await t.enterText(fields.last, '1.5');
    await t.tap(find.text('Save product'));
    await t.pumpAndSettle();
    expect(find.textContaining('Enter Rs.'), findsOneWidget);
    expect(find.textContaining('whole number'), findsOneWidget);
  });
  testWidgets('adjust preview follows quantity and direction', (t) async {
    await t.pumpWidget(app(AdjustStockSheet(bottle(14))));
    await t.tap(find.byIcon(Icons.add));
    await t.pumpAndSettle();
    expect(find.text('New stock will be: 16 bottles'), findsOneWidget);
    await t.tap(find.text('Remove stock'));
    await t.pumpAndSettle();
    expect(find.text('New stock will be: 12 bottles'), findsOneWidget);
  });
  testWidgets('empty catalogue and debounced search with no matches', (
    t,
  ) async {
    final repo = FakeProducts();
    await t.pumpWidget(app(const StockScreen(), repo: repo));
    await t.pumpAndSettle();
    expect(find.text('Add your first product'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'oil');
    await t.pump(const Duration(milliseconds: 350));
    expect(repo.query, '');
    await t.pump(const Duration(milliseconds: 60));
    await t.pumpAndSettle();
    expect(find.text('Oil'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'xyz');
    await t.pump(const Duration(milliseconds: 420));
    await t.pumpAndSettle();
    expect(find.text("Nothing matches 'xyz'"), findsOneWidget);
  });
}
