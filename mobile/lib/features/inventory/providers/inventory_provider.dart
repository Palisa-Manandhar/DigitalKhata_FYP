import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/inventory_repository.dart';

final inventoryRepositoryProvider = Provider((ref) {
  ref.watch(authProvider.select((s) => s.user?.id));
  return InventoryRepository(ref.watch(repositoryProvider).api);
});
final lowStockProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(inventoryRepositoryProvider).low(),
  retry: (n, e) => null,
);
final inventoryProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(inventoryRepositoryProvider).summary(),
  retry: (n, e) => null,
);
