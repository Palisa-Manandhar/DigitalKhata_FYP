import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../../products/providers/product_detail_provider.dart';
import '../../purchases/providers/purchase_detail_provider.dart';
import '../../purchases/providers/purchase_list_provider.dart';
import '../data/brand_repository.dart';
import '../models/brand.dart';

final brandRepositoryProvider = Provider((ref) {
  ref.watch(authProvider.select((a) => a.user?.id));
  return BrandRepository(ref.watch(repositoryProvider).api);
});
final brandsProvider = FutureProvider.autoDispose.family<BrandPage, BrandQuery>(
  (ref, q) => ref.watch(brandRepositoryProvider).list(q),
  retry: (n, e) => null,
);
final brandProvider = FutureProvider.autoDispose.family<Brand, String>(
  (ref, id) => ref.watch(brandRepositoryProvider).detail(id),
  retry: (n, e) => null,
);
void refreshBrands(WidgetRef ref) {
  refreshStock(ref);
  ref.invalidate(productDetailProvider);
  ref.invalidate(purchaseDetailProvider);
  ref.invalidate(purchaseListProvider);
}
