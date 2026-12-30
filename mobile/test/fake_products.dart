import 'package:digital_khata/features/inventory/providers/inventory_provider.dart';
import 'package:digital_khata/features/inventory/data/inventory_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:digital_khata/features/sales/sales.dart';
import 'package:digital_khata/features/products/data/product_repository.dart';
import 'package:digital_khata/features/products/models/product.dart';
import 'package:digital_khata/features/products/providers/product_list_provider.dart';
import 'package:digital_khata/features/categories/providers/category_provider.dart';

Product bottle(num stock, {String name = 'Oil'}) => Product.fromJson({
  'id': name,
  'name': name,
  'unit': 'BOTTLE',
  'sellingPricePaisa': 32000,
  'stockQuantity': stock,
  'lowStockLevel': 6,
  'stockStatus': stock == 0
      ? 'OUT'
      : stock <= 6
      ? 'LOW'
      : 'IN_STOCK',
  'isActive': true,
});

class FakeProducts extends Fake implements ProductRepository {
  String query = '';
  @override
  Future<ProductPage> list(
    ProductFilter f, {
    int page = 1,
    int size = 20,
  }) async {
    query = f.search;
    if (f.stock == 'OUT') {
      return (items: [bottle(0, name: 'Amul Butter 500g')], total: 1);
    }
    if (f.stock == 'LOW') return (items: [bottle(4)], total: 7);
    final items = query == 'oil' ? [bottle(14)] : <Product>[];
    return (items: items, total: items.length);
  }

  @override
  Future<StockSummary> summary() async => (total: 0, low: 0, out: 0, value: 0);
}

final fakeStock = productsProvider.overrideWithValue(FakeProducts());
final emptyCategories = categoriesProvider.overrideWith((ref) async => []);

class FakeInventory extends Fake implements InventoryRepository {
  @override
  Future<List<Bill>> sales() async => [];
  @override
  Future<Inventory> summary() async =>
      (active: 8, low: 7, out: 1, incoming: 0, value: 0);
  @override
  Future<List<LowGroup>> low([Map<String, String> filters = const {}]) async =>
      [
        LowGroup.fromJson({
          'supplierName': 'Demo',
          'effectiveLeadTimeDays': 2,
          'items': [
            for (int i = 0; i < 8; i++)
              {
                'productId': 'p$i',
                'name': i == 0 ? 'Amul Butter 500g' : 'Product $i',
                'unit': 'PACKET',
                'stockQuantity': i,
                'onOrder': 0,
                'suggestedQuantity': 12 - i,
                'effectiveLeadTimeDays': 2,
              },
          ],
        }),
      ];
}

final fakeInventory = inventoryRepositoryProvider.overrideWithValue(
  FakeInventory(),
);
