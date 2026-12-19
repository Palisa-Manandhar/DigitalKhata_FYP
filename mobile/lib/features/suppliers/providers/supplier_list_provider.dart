import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/supplier_repository.dart';
import '../models/supplier.dart';

final supplierRepositoryProvider = Provider((ref) {
  ref.watch(authProvider.select((s) => s.user?.id));
  return SupplierRepository(ref.watch(repositoryProvider).api);
});
typedef SupplierQuery = ({String search, String status, int page});
final supplierListProvider = FutureProvider.autoDispose
    .family<SuppliersPage, SupplierQuery>(
      (ref, q) => ref
          .watch(supplierRepositoryProvider)
          .list(q.search, status: q.status, page: q.page),
      retry: (n, e) => null,
    );
