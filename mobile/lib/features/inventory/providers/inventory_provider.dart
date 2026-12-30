import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/inventory_repository.dart';
import '../../products/models/product.dart';

final inventoryRepositoryProvider = Provider((ref) {
  ref.watch(authProvider.select((s) => s.user?.id));
  return InventoryRepository(ref.watch(repositoryProvider).api);
});
final lowStockProvider = FutureProvider.autoDispose
    .family<List<LowGroup>, ProductFilter>(
      (ref, f) => ref.watch(inventoryRepositoryProvider).low({
        if (f.brand.isNotEmpty) 'brandId': f.brand,
        if (f.category.isNotEmpty) 'categoryId': f.category,
        if (f.stock.isNotEmpty) 'stockStatus': f.stock,
      }),
      retry: (n, e) => null,
    );
final inventoryProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(inventoryRepositoryProvider).summary(),
  retry: (n, e) => null,
);
