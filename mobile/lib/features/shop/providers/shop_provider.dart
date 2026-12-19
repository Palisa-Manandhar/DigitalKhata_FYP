import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/shop_repository.dart';
import '../models/shop_profile.dart';

final shopRepositoryProvider = Provider(
  (ref) => ShopRepository(ref.watch(repositoryProvider).api),
);
final shopProvider = FutureProvider.autoDispose<ShopProfile>((ref) {
  ref.watch(authProvider.select((s) => s.user?.id));
  return ref.watch(shopRepositoryProvider).load();
}, retry: (count, error) => null);
