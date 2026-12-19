import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../products/providers/product_detail_provider.dart';
import '../../suppliers/providers/supplier_detail_provider.dart';
import '../models/purchase.dart';
import 'purchase_list_provider.dart';

final purchaseDetailProvider = FutureProvider.autoDispose
    .family<Purchase, String>(
      (ref, id) => ref.watch(purchaseRepositoryProvider).detail(id),
      retry: (n, e) => null,
    );
void refreshPurchases(WidgetRef ref, {String? id}) {
  ref.invalidate(purchaseListProvider);
  if (id != null) ref.invalidate(purchaseDetailProvider(id));
  refreshStock(ref);
  refreshSuppliers(ref);
}
