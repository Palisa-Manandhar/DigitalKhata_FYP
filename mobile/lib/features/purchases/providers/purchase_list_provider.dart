import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/purchase_repository.dart';
import '../models/purchase.dart';

final purchaseRepositoryProvider = Provider((ref) {
  ref.watch(authProvider.select((a) => a.user?.id));
  return PurchaseRepository(ref.watch(repositoryProvider).api);
});
final purchaseListProvider = FutureProvider.autoDispose
    .family<PurchasePage, PurchaseQuery>(
      (ref, q) => ref.watch(purchaseRepositoryProvider).list(q),
      retry: (n, e) => null,
    );
