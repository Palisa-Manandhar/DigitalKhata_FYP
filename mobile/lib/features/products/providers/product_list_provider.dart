import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/product_repository.dart';
import '../models/product.dart';

final productsProvider = Provider((ref) {
  ref.watch(authProvider.select((a) => a.user?.id));
  return ProductRepository(ref.watch(repositoryProvider).api);
});
final summaryProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(productsProvider).summary(),
  retry: (n, e) => null,
);
typedef PageKey = ({ProductFilter filter, int page});
final productListProvider = FutureProvider.autoDispose
    .family<ProductPage, PageKey>(
      (ref, key) =>
          ref.watch(productsProvider).list(key.filter, page: key.page),
      retry: (n, e) => null,
    );
