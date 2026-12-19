import '../../inventory/providers/inventory_provider.dart';
import '../../shopkeeper/providers/dashboard_provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../products/providers/product_detail_provider.dart';
import '../models/supplier.dart';
import 'supplier_list_provider.dart';

final supplierDetailProvider = FutureProvider.autoDispose
    .family<Supplier, String>(
      (ref, id) => ref.watch(supplierRepositoryProvider).detail(id),
      retry: (n, e) => null,
    );
final productSuppliersProvider = FutureProvider.autoDispose
    .family<List<SupplierProduct>, String>(
      (ref, id) => ref.watch(supplierRepositoryProvider).forProduct(id),
      retry: (n, e) => null,
    );
void refreshSuppliers(WidgetRef ref, {bool deleted = false}) {
  ref.invalidate(supplierListProvider);
  if (!deleted) ref.invalidate(supplierDetailProvider);
  ref.invalidate(productSuppliersProvider);
  ref.invalidate(productDetailProvider);
  ref.invalidate(inventoryProvider);
  ref.invalidate(lowStockProvider);
  ref.invalidate(dashboardProvider);
}
