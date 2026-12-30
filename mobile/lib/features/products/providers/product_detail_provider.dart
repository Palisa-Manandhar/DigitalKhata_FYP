import '../../inventory/providers/inventory_provider.dart';
import '../../sales/performance.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/providers/category_provider.dart';
import '../../brands/providers/brand_provider.dart';
import '../../suppliers/providers/supplier_detail_provider.dart';
import '../../shopkeeper/providers/dashboard_provider.dart';
import '../models/product.dart';
import 'product_list_provider.dart';

final productDetailProvider = FutureProvider.autoDispose
    .family<Product, String>(
      (ref, id) => ref.watch(productsProvider).detail(id),
      retry: (n, e) => null,
    );
void refreshStock(WidgetRef ref, {String? id}) {
  if (id != null) ref.invalidate(productDetailProvider(id));
  ref.invalidate(productListProvider);
  ref.invalidate(summaryProvider);
  ref.invalidate(categoriesProvider);
  ref.invalidate(supplierDetailProvider);
  ref.invalidate(brandProvider);
  ref.invalidate(brandsProvider);
  ref.invalidate(dashboardProvider);
  ref.invalidate(inventoryProvider);
  ref.invalidate(lowStockProvider);
  ref.invalidate(performanceProvider);
}
