import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/category_repository.dart';
import '../models/category.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => ApiCategoryRepository(ref.watch(repositoryProvider).api),
);
final categoriesProvider = FutureProvider.autoDispose<List<Category>>((ref) {
  ref.watch(authProvider.select((s) => s.user?.id));
  return ref.watch(categoryRepositoryProvider).list();
}, retry: (count, error) => null);
