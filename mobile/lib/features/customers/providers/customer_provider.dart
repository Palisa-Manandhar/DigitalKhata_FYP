import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/customer_repository.dart';
import '../models/customer.dart';

final customerRepositoryProvider = Provider((ref) {
  ref.watch(authProvider.select((state) => state.user?.id));
  return CustomerRepository(ref.watch(repositoryProvider).api);
});

final customerListProvider = FutureProvider.autoDispose
    .family<CustomerPage, CustomerQuery>(
      (ref, query) => ref.watch(customerRepositoryProvider).list(query),
      retry: (n, e) => null,
    );
final customerDetailProvider = FutureProvider.autoDispose
    .family<Customer, String>(
      (ref, id) => ref.watch(customerRepositoryProvider).detail(id),
      retry: (n, e) => null,
    );

void refreshCustomers(WidgetRef ref, String id) {
  ref.invalidate(customerListProvider);
  ref.invalidate(customerDetailProvider(id));
}
