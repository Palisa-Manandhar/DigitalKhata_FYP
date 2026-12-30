import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:digital_khata/features/purchases/models/purchase.dart';
import 'package:digital_khata/features/purchases/data/purchase_repository.dart';
import 'package:digital_khata/features/purchases/providers/purchase_list_provider.dart';
import 'package:digital_khata/features/purchases/providers/purchase_draft_provider.dart';
import 'package:digital_khata/features/purchases/screens/receive_purchase_screen.dart';
import 'package:digital_khata/features/purchases/screens/new_purchase_screen.dart';
import 'package:digital_khata/features/purchases/widgets/purchase_row.dart';
import 'package:digital_khata/features/inventory/screens/low_stock_screen.dart';
import 'package:digital_khata/features/inventory/providers/inventory_provider.dart';
import 'package:digital_khata/features/inventory/data/inventory_repository.dart';

import 'fake_products.dart';

Purchase sample([String status = 'ORDERED']) => Purchase.fromJson({
  'id': 'p',
  'purchaseNumber': 'PUR-0001',
  'supplierId': 's',
  'supplier': {'name': 'Rice House'},
  'status': status,
  'totalPaisa': 1875,
  'createdAt': '2026-12-19T05:00:00Z',
  'orderedAt': '2026-12-19T05:00:00Z',
  'expectedAt': '2026-12-21T05:00:00Z',
  'receivedAt': status == 'RECEIVED' ? '2026-12-21T05:00:00Z' : null,
  'items': [
    {
      'id': 'i',
      'productId': 'r',
      'product': {'name': 'Rice', 'unit': 'KG'},
      'orderedQuantity': 1.5,
      'unitCostPaisa': 1250,
      'lineTotalPaisa': 1875,
    },
  ],
});

class StockStub extends FakeInventory {
  @override
  Future<List<LowGroup>> low([Map<String, String> filters = const {}]) async =>
      [
        ...await super.low(),
        LowGroup.fromJson({
          'supplierName': null,
          'items': [
            {
              'productId': 's',
              'name': 'Salt',
              'unit': 'KG',
              'stockQuantity': 0,
              'onOrder': 1,
              'suggestedQuantity': 4,
            },
          ],
        }),
      ];
}

class Repo extends Fake implements PurchaseRepository {
  Map<String, dynamic>? receipt;
  @override
  Future<void> action(
    String id,
    String action, {
    Map<String, dynamic>? body,
  }) async {
    receipt = body;
  }
}

Widget app(Widget screen, {Repo? repo}) => ProviderScope(
  overrides: [
    purchaseRepositoryProvider.overrideWithValue(repo ?? Repo()),
    inventoryRepositoryProvider.overrideWithValue(StockStub()),
  ],
  child: MaterialApp(home: Scaffold(body: screen)),
);
void main() {
  test('preview rounds half paisa per line and totals in paisa', () {
    final draft = PurchaseDraft(sample());
    expect(draft.total, 1875);
    expect(previewPaisa(0.5, 1), 1);
    draft.lines.add(DraftLine('t', 'Tea', 'PACKET', 299));
    expect(draft.total, 2174);
  });
  test('empty and duplicate drafts are invalid', () {
    final draft = PurchaseDraft(null);
    expect(draft.validate(), 'Add at least one item');
    draft.lines.addAll([
      DraftLine('a', 'Rice', 'KG', 1250),
      DraftLine('a', 'Rice', 'KG', 1250),
    ]);
    expect(draft.validate(), 'Each product can only appear once');
  });
  testWidgets('cannot save a purchase without items', (t) async {
    await t.pumpWidget(app(const NewPurchaseScreen()));
    await t.tap(find.text('Save draft'));
    await t.pumpAndSettle();
    expect(find.text('Add at least one item'), findsOneWidget);
  });
  testWidgets('receive defaults to ordered quantity and warns above ordered', (
    t,
  ) async {
    final repo = Repo();
    await t.pumpWidget(app(ReceivePurchaseScreen(sample()), repo: repo));
    await t.pumpAndSettle();
    final qty = find.byType(TextField).first;
    expect(t.widget<TextField>(qty).controller!.text, '1.5');
    expect(find.text('12.50'), findsOneWidget);
    await t.enterText(qty, '2');
    await t.pumpAndSettle();
    expect(find.textContaining('More than ordered'), findsOneWidget);
    await t.tap(find.textContaining('Receive stock'));
    await t.pumpAndSettle();
    expect(repo.receipt, isNull);
    await t.tap(find.text('Confirm'));
    await t.pumpAndSettle();
    expect(repo.receipt!['items'][0]['receivedQuantity'], 2);
  });
  testWidgets('purchase rows show status and dates', (t) async {
    for (final e in {
      'DRAFT': 'Draft',
      'ORDERED': 'Expected',
      'RECEIVED': 'Received',
      'CANCELLED': 'Cancelled',
    }.entries) {
      await t.pumpWidget(app(PurchaseRow(sample(e.key), () {})));
      expect(find.textContaining(e.value), findsOneWidget);
    }
  });
  testWidgets('low stock supplier groups and selection count', (t) async {
    await t.pumpWidget(app(const LowStockScreen()));
    await t.pumpAndSettle();
    expect(find.textContaining('Demo · delivers in 2 days'), findsOneWidget);
    await t.tap(find.byType(Checkbox).first);
    await t.pumpAndSettle();
    expect(find.text('Make purchase list (1)'), findsOneWidget);
    await t.drag(find.byType(ListView), const Offset(0, -900));
    await t.pumpAndSettle();
    expect(find.text('No supplier yet'), findsOneWidget);
    expect(find.text('Choose supplier'), findsOneWidget);
    expect(find.text('1 on order'), findsOneWidget);
  });
}
