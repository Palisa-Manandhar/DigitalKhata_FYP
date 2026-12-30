import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:digital_khata/features/brands/data/brand_repository.dart';
import 'package:digital_khata/features/brands/models/brand.dart';
import 'package:digital_khata/features/brands/providers/brand_provider.dart';
import 'package:digital_khata/features/products/models/product.dart';
import 'package:digital_khata/features/products/models/product_display.dart';
import 'package:digital_khata/features/products/screens/product_form_screen.dart';
import 'package:digital_khata/features/products/widgets/filter_sheet.dart';
import 'package:digital_khata/features/products/providers/product_list_provider.dart';

import 'package:digital_khata/features/brands/screens/brands_screen.dart';

import 'fake_products.dart';

import 'package:digital_khata/features/inventory/screens/low_stock_screen.dart';
import 'package:digital_khata/features/inventory/providers/inventory_provider.dart';
import 'package:digital_khata/features/inventory/data/inventory_repository.dart';

import 'package:digital_khata/features/categories/providers/category_provider.dart';
import 'package:digital_khata/features/categories/models/category.dart';

class TestBrands extends Fake implements BrandRepository {
  @override
  Future<Brand> detail(String id) async => rows.firstWhere((b) => b.id == id);
  final rows = [
    const Brand(id: 'a', name: 'Wai Wai'),
    const Brand(id: 'b', name: 'Current'),
    const Brand(id: 'old', name: 'Legacy', active: false, productCount: 2),
  ];
  @override
  Future<BrandPage> list(BrandQuery q) async {
    final items = rows
        .where((b) => q.status == 'ALL' || (q.status == 'ACTIVE') == b.active)
        .where((b) => b.name.toLowerCase().contains(q.search.toLowerCase()))
        .toList();
    return (items: items, total: items.length);
  }

  @override
  Future<Brand> save(String name, {String? id}) async {
    final brand = Brand(id: 'new', name: name);
    rows.add(brand);
    return brand;
  }
}

class FilteredStock extends FakeInventory {
  Map<String, String>? query;
  @override
  Future<List<LowGroup>> low([Map<String, String> filters = const {}]) async {
    query = filters;
    if (filters.isEmpty) return super.low();
    return [];
  }
}

class SavedProducts extends FakeProducts {
  Map<String, dynamic>? saved;
  @override
  Future<void> save(Map<String, dynamic> data, String? id) async {
    saved = data;
  }
}

void main() {
  test('display labels for loose and packaged products', () {
    expect(productDisplayName({'name': 'Rice'}), 'Rice');
    final row = {
      'name': 'Noodles',
      'brand': {'name': 'Wai Wai'},
      'variant': 'Chicken',
      'packSize': '75.000',
      'packUnit': 'GRAM',
    };
    expect(productDisplayName(row), 'Wai Wai Noodles Chicken 75 g');
    expect(
      productDisplayName({...row, 'name': 'Wai Wai Noodles Chicken'}),
      'Wai Wai Noodles Chicken 75 g',
    );
  });
  test('brand combines with category and survives filter updates', () {
    const filter = ProductFilter(category: 'food', brand: 'a', stock: 'LOW');
    expect(filter.copy(search: 'veg').query, containsPair('brandId', 'a'));
    expect(
      filter.copy(brand: 'UNBRANDED').query,
      containsPair('categoryId', 'food'),
    );
    expect(filter.copy(brand: ''), isNot(filter));
    expect(filter.copy(brand: '').query.containsKey('brandId'), isFalse);
  });
  Future<void> tap(WidgetTester t, String label) async {
    await t.pumpAndSettle();
    final target = find.text(label).last;
    await Scrollable.ensureVisible(t.element(target), alignment: .5);
    await t.pumpAndSettle();
    if (target.hitTestable().evaluate().isEmpty) {
      await Scrollable.ensureVisible(t.element(target), alignment: .5);
    }
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
  }

  Future<SavedProducts> mount(
    WidgetTester t,
    Widget child, {
    FilteredStock? stock,
  }) async {
    final repo = SavedProducts();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 640);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith(
            (ref) async => [
              const Category('food', 'Snacks', 0),
              const Category('grain', 'Grains', 1),
            ],
          ),
          if (stock == null)
            fakeInventory
          else
            inventoryRepositoryProvider.overrideWithValue(stock),
          productsProvider.overrideWithValue(repo),
          brandRepositoryProvider.overrideWithValue(TestBrands()),
        ],
        child: MaterialApp(home: Scaffold(body: child)),
      ),
    );
    await t.pumpAndSettle();
    return repo;
  }

  testWidgets(
    'search, select, remove and create inline while keeping form values',
    (t) async {
      final repo = await mount(t, const ProductFormScreen());
      final fields = find.byType(TextFormField);
      await t.enterText(fields.first, 'Noodles');
      await t.enterText(fields.at(1), '25');
      await tap(t, 'Save product');
      expect(repo.saved, isNull);
      expect(find.text('Select a category for this product'), findsOneWidget);
      await t.tap(find.byType(DropdownButton<String>).first);
      await tap(t, 'Snacks');
      await tap(t, 'No brand');
      await t.enterText(find.byKey(const ValueKey('brand-search')), 'current');
      await t.pump(const Duration(milliseconds: 350));
      await t.pumpAndSettle();
      expect(find.text('Wai Wai'), findsNothing);
      expect(find.text('Current'), findsOneWidget);
      await tap(t, 'Current');
      expect(find.text('Current'), findsOneWidget);
      await tap(t, 'Current');
      await tap(t, 'No brand');
      await tap(t, 'No brand');
      await tap(t, '+ Add new brand');
      await t.enterText(find.byKey(const ValueKey('brand-name')), 'Rara');
      await tap(t, 'Save');
      expect(find.text('Rara'), findsOneWidget);
      expect(find.text('Noodles'), findsOneWidget);
      await t.enterText(fields.last, '10');
      await tap(t, 'Save product');
      expect(repo.saved, containsPair('categoryId', 'food'));
      expect(repo.saved, containsPair('brandId', 'new'));
      expect(repo.saved, containsPair('packSize', null));
      expect(repo.saved, containsPair('openingStock', 10));
    },
  );
  testWidgets(
    'management status and counts, inactive brands hidden on assignment',
    (t) async {
      await mount(t, const BrandsScreen());
      expect(find.text('Legacy (inactive)'), findsNothing);
      await t.tap(find.text('Inactive'));
      await t.pump();
      await t.pumpAndSettle();
      expect(find.text('Legacy (inactive)'), findsOneWidget);
      expect(find.text('2 products'), findsOneWidget);
      await t.tap(find.text('All'));
      await t.pump();
      await t.pumpAndSettle();
      expect(find.text('Current'), findsOneWidget);
    },
  );

  testWidgets(
    'optional metadata in edit form can be removed without changing stock',
    (t) async {
      final product = Product.fromJson({
        'id': 'p',
        'name': 'Flour',
        'brand': {'id': 'old', 'name': 'Legacy', 'isActive': false},
        'variant': 'Fine',
        'packUnit': 'KG',
        'packSize': 1.5,
        'unit': 'PIECE',
        'sellingPricePaisa': 3000,
        'stockQuantity': 10,
        'lowStockLevel': 2,
        'stockStatus': 'IN_STOCK',
        'isActive': true,
      });
      final repo = await mount(t, ProductFormScreen(product: product));
      expect(find.text('Legacy (inactive)'), findsOneWidget);
      await tap(t, 'Legacy (inactive)');
      expect(find.widgetWithText(ListTile, 'Legacy (inactive)'), findsNothing);
      await tap(t, 'No brand');
      final fields = find.byType(TextFormField);
      await t.enterText(fields.at(5), '');
      await t.enterText(fields.at(6), '');
      await tap(t, 'kg');
      await tap(t, 'None');
      await tap(t, 'Save product');
      expect(repo.saved, containsPair('brandId', null));
      expect(repo.saved, containsPair('variant', null));
      expect(repo.saved, containsPair('packSize', null));
      expect(repo.saved, containsPair('packUnit', null));
      expect(repo.saved!.containsKey('openingStock'), isFalse);
      expect(repo.saved!.containsKey('stockQuantity'), isFalse);
    },
  );
  testWidgets('changing category keeps the brand, price and variant on edit', (
    t,
  ) async {
    final product = Product.fromJson({
      'id': 'bar',
      'name': 'Oats',
      'unit': 'PACKET',
      'categoryId': 'grain',
      'category': {'name': 'Grains'},
      'brand': {'id': 'a', 'name': 'Wai Wai', 'isActive': true},
      'variant': 'Honey',
      'sellingPricePaisa': 1800,
      'stockQuantity': 20,
      'lowStockLevel': 3,
      'stockStatus': 'IN_STOCK',
      'isActive': true,
    });
    final repo = await mount(t, ProductFormScreen(product: product));
    await tap(t, 'Grains');
    await tap(t, 'Snacks');
    await tap(t, 'Save product');
    expect(repo.saved, containsPair('categoryId', 'food'));
    expect(repo.saved, containsPair('brandId', 'a'));
    expect(repo.saved, containsPair('variant', 'Honey'));
    expect(repo.saved, containsPair('sellingPricePaisa', 1800));
    expect(repo.saved!.containsKey('openingStock'), isFalse);
  });
  testWidgets('restock filters combine without keeping hidden items selected', (
    t,
  ) async {
    final inventory = FilteredStock();
    await mount(t, const LowStockScreen(), stock: inventory);
    await t.tap(find.byType(Checkbox).first);
    await t.pumpAndSettle();
    expect(find.text('Make purchase list (1)'), findsOneWidget);
    await tap(t, 'Filters');
    await tap(t, 'All categories');
    await tap(t, 'Snacks');
    await tap(t, 'All brands');
    await tap(t, 'Current');
    await tap(t, 'Low and out of stock');
    await tap(t, 'Out of stock');
    await tap(t, 'Apply filters');
    expect(inventory.query, {
      'brandId': 'b',
      'categoryId': 'food',
      'stockStatus': 'OUT',
    });
    expect(
      find.text('No low-stock products match these filters.'),
      findsOneWidget,
    );
    await tap(t, 'Clear');
    expect(inventory.query, isEmpty);
    expect(find.text('Make purchase list (0)'), findsOneWidget);
  });
  testWidgets('incomplete pack blocks submission', (t) async {
    final repo = await mount(t, const ProductFormScreen());
    final fields = find.byType(TextFormField);
    await t.enterText(fields.first, 'Rice');
    await t.enterText(fields.at(1), '50');
    await t.enterText(fields.at(6), '75');
    await tap(t, 'Save product');
    expect(find.text('Choose a pack unit'), findsOneWidget);
    expect(repo.saved, isNull);
  });
  testWidgets('unbranded filter retains category', (t) async {
    await mount(t, const FilterSheet(ProductFilter(category: 'food')));
    await tap(t, 'All brands');
    await tap(t, 'Unbranded');
    expect(find.text('Unbranded'), findsOneWidget);
  });
}
